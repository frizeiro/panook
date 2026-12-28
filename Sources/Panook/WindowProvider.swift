//
//  WindowProvider.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import ApplicationServices
import OSLog
import PanookCore

/// Knows the switchable windows of every regular app, on every Space, and in which order they were used.
///
/// The Accessibility API only lists the windows of the current Space, so windows are remembered in a `WindowCache` as they are seen: on each Space change, app activation, window creation or focus change (`WindowEventObserver`) and switcher session.
///
/// When `findsAllSpaces` is on, `PrivateWindowFinder` also finds the windows of every Space when Panook starts and when an app launches. If it is missing or looks broken, Panook is in limited mode: a window on a Space not visited since Panook started is unknown until that Space is visited once.
@MainActor
final class WindowProvider {

    // MARK: - Internal Variables

    /// Windows of one moment, with the accessibility elements needed to focus them.
    struct Snapshot {
        let items: [WindowItem]
        let elements: [WindowItem.ID: AXUIElement]

        static var empty: Snapshot {
            Snapshot(
                items: [],
                elements: [:]
            )
        }
    }

    /// Whether to look for windows on every Space with `PrivateWindowFinder`. Turning it on looks right away.
    var findsAllSpaces = true {
        didSet {
            if findsAllSpaces, !oldValue {
                discoverAllSpaces()
            }
        }
    }

    /// Whether windows are only found Space by Space, although the lookup on every Space is on: its functions are missing or it found nothing.
    var isLimitedMode: Bool {
        findsAllSpaces && (PrivateWindowFinder.shared == nil || lookupLooksBroken)
    }

    // MARK: - Static Private Variables

    /// Debug-level only: not stored, visible with `log stream --level debug --predicate 'subsystem == "io.github.frizeiro.panook"'`.
    private static let log = Logger(
        subsystem: "io.github.frizeiro.panook",
        category: "windows"
    )

    /// Upper bound for each accessibility call, so an unresponsive app cannot freeze the switcher.
    private static let messagingTimeout: Float = 0.25

    /// Wait after a Space change or app activation, so the new Space and focused window are settled before reading.
    private static let settleDelay: Duration = .milliseconds(300)

    /// Wait after an app launches before observing it, so its Accessibility interface is up.
    private static let launchDelay: Duration = .seconds(1)

    // MARK: - Private Variables

    private let cache = WindowCache()
    private let events = WindowEventObserver()
    private var recency = AppRecencyTracker()
    private var windowRecency = WindowRecency()
    private var aliases = WindowAliases()
    private let titleRules: TitleRulesFile
    private var lookupLooksBroken = false

    /// Increases on every Space change; used to tell a background tab from a window on another Space.
    private var spaceEpoch = 0
    nonisolated(unsafe) private var observers: [NSObjectProtocol] = []

    // MARK: - Life Cycle

    init(
        titleRules: TitleRulesFile,
        findsAllSpaces: Bool
    ) {
        self.titleRules = titleRules
        self.findsAllSpaces = findsAllSpaces
        seedRecencyFromScreenOrder()
        scanCurrentSpace()
        touchFocusedWindow(of: NSWorkspace.shared.frontmostApplication)
        observeWorkspace()
        startWindowEvents()
        discoverAllSpaces()
    }

    deinit {
        let center = NSWorkspace.shared.notificationCenter
        observers.forEach(center.removeObserver)
    }

    // MARK: - Internal Methods

    /// Refreshes the current Space and returns every known window, already in switcher order.
    func snapshot() -> Snapshot {
        let apps = Self.switchableApps()
        let appsByPID = Dictionary(uniqueKeysWithValues: apps.map { ($0.processIdentifier, $0) })
        cache.removeApps(notIn: Set(appsByPID.keys))

        let listed = scanCurrentSpace(apps)
        titleRules.reloadIfChanged()
        let rules = titleRules.rules
        touchFocusedWindow(of: NSWorkspace.shared.frontmostApplication)

        var items: [WindowItem] = []
        var elements: [WindowItem.ID: AXUIElement] = [:]
        var frames: [(id: WindowItem.ID, frame: StackingMatcher.Frame)] = []
        var closed = Set<WindowItem.ID>()

        for entry in cache.entries {
            guard let app = appsByPID[entry.id.pid] else { continue }
            AXUIElementSetMessagingTimeout(entry.element, Self.messagingTimeout)
            guard !Self.isClosed(entry.element) else {
                closed.insert(entry.id)
                continue
            }

            var item = Self.item(
                for: entry,
                app: app,
                rules: rules
            )
            item.customName = aliases.name(for: entry.id)
            items.append(item)
            elements[entry.id] = entry.element
            if listed.contains(entry.id), !item.isMinimized, let frame = Self.frame(of: entry.element) {
                frames.append((id: entry.id, frame: frame))
            }
        }

        let tabs = backgroundTabs(
            among: items,
            elements: elements,
            appsByPID: appsByPID
        )
        if !tabs.isEmpty {
            items.removeAll { tabs.contains($0.id) }
            tabs.forEach { elements[$0] = nil }
            frames.removeAll { tabs.contains($0.id) }
        }

        cache.remove(closed.union(tabs))
        windowRecency.retain(only: Set(elements.keys))
        aliases.retain(only: Set(elements.keys))

        let stackingOrder = StackingMatcher.stackingOrder(
            windows: frames,
            screenWindows: Self.screenWindows()
        )
        return Snapshot(
            items: WindowOrdering.ordered(
                items,
                recency: recency,
                windowRecency: windowRecency,
                stackingOrder: stackingOrder
            ),
            elements: elements
        )
    }

    /// Gives a window a name shown in place of its title, for as long as the window exists; a blank name removes it.
    func setName(
        _ name: String,
        for id: WindowItem.ID
    ) {
        aliases.setName(name, for: id)
    }

    /// Records a window the user switched to through Panook.
    func didSwitch(to id: WindowItem.ID) {
        windowRecency.didFocus(id)
    }

    /// Observes every running app. Call again once the Accessibility permission is granted; apps already observed are skipped.
    func observeWindowEvents() {
        for app in Self.switchableApps() {
            events.observe(app.processIdentifier)
        }
        discoverAllSpaces()
    }

    // MARK: - Private Methods

    /// Finds the windows of every Space with `PrivateWindowFinder`, off the main thread, and remembers the ones that are not background tabs. With every app, it also checks that the lookup still works.
    private func discoverAllSpaces(_ apps: [NSRunningApplication]? = nil) {
        guard findsAllSpaces, AXIsProcessTrusted(), let finder = PrivateWindowFinder.shared else { return }
        let isFullLookup = apps == nil
        let apps = apps ?? Self.switchableApps()
        var listed: [Int32: Int] = [:]
        if isFullLookup {
            scanCurrentSpace(apps).forEach { listed[$0.pid, default: 0] += 1 }
        }
        let pids = apps.map(\.processIdentifier)

        Task.detached(priority: .utility) { [weak self] in
            let start = Date()
            let found = pids.map { (pid: $0, windows: finder.windows(of: $0)) }
            let elapsed = Int(Date().timeIntervalSince(start) * 1000)
            await self?.absorb(
                found,
                listed: isFullLookup ? listed : nil,
                elapsed: elapsed
            )
        }
    }

    private func absorb(
        _ found: [(pid: Int32, windows: [PrivateWindowFinder.FoundWindow])],
        listed: [Int32: Int]?,
        elapsed: Int
    ) {
        guard let finder = PrivateWindowFinder.shared else { return }
        let spaceCounts = found.flatMap(\.windows).reduce(into: [CGWindowID: Int?]()) { counts, window in
            counts[window.windowID] = finder.spaceCount(of: window.windowID)
        }
        // Same safeguard as `AllSpacesLookup.backgroundTabs`: if no window is on any Space, the answer cannot be trusted.
        let spacesAreKnown = spaceCounts.values.contains { ($0 ?? 0) > 0 }
        var added = 0
        for (pid, windows) in found {
            guard let app = NSRunningApplication(processIdentifier: pid), !app.isTerminated else { continue }
            let kept = windows.filter { window in
                let spaceCount = spaceCounts[window.windowID] ?? nil
                return !spacesAreKnown || window.isMinimized || app.isHidden || spaceCount != 0
            }
            added += kept.count
            cache.merge(
                kept.map(\.element),
                pid: pid
            )
        }
        if let listed {
            lookupLooksBroken = AllSpacesLookup.looksBroken(
                listed: listed,
                found: Dictionary(uniqueKeysWithValues: found.map { ($0.pid, $0.windows.count) })
            )
        }
        Self.log.debug("all-Spaces lookup: \(found.count) app(s), \(added) window(s) kept, \(elapsed) ms, broken \(self.lookupLooksBroken)")
    }

    /// Windows that are background tabs, told by the window server (they are on no Space). Empty when the lookup is off or unavailable.
    private func backgroundTabs(
        among items: [WindowItem],
        elements: [WindowItem.ID: AXUIElement],
        appsByPID: [Int32: NSRunningApplication]
    ) -> Set<WindowItem.ID> {
        guard findsAllSpaces, !lookupLooksBroken, let finder = PrivateWindowFinder.shared else { return [] }
        let infos = items.compactMap { item -> AllSpacesLookup.SpaceInfo? in
            guard let element = elements[item.id] else { return nil }
            return AllSpacesLookup.SpaceInfo(
                id: item.id,
                spaceCount: finder.windowID(of: element).flatMap(finder.spaceCount(of:)),
                isMinimized: item.isMinimized,
                isAppHidden: appsByPID[item.id.pid]?.isHidden ?? false
            )
        }
        return AllSpacesLookup.backgroundTabs(infos)
    }

    /// Reads the windows the Accessibility API lists right now (current Space) and adds them to the cache. Returns their ids.
    @discardableResult
    private func scanCurrentSpace(_ apps: [NSRunningApplication] = WindowProvider.switchableApps()) -> Set<WindowItem.ID> {
        var listed = Set<WindowItem.ID>()
        for app in apps {
            listed.formUnion(scan(app))
        }
        return listed
    }

    /// Reads the app's windows on the current Space, remembers them and forgets the ones that became background tabs.
    @discardableResult
    private func scan(_ app: NSRunningApplication) -> [WindowItem.ID] {
        let pid = app.processIdentifier
        let appElement = Self.appElement(pid)
        let windows: [AXUIElement] = Self.attribute(appElement, kAXWindowsAttribute) ?? []
        let switchable = windows.filter { window in
            AXUIElementSetMessagingTimeout(window, Self.messagingTimeout)
            return WindowOrdering.isSwitchable(subrole: Self.attribute(window, kAXSubroleAttribute))
        }
        let listed = cache.merge(
            switchable,
            pid: pid
        )

        // A hidden app lists no windows; that says nothing about tabs.
        if !app.isHidden, !switchable.isEmpty {
            removeHiddenTabs(
                pid: pid,
                listed: listed,
                listedFrames: switchable.compactMap(Self.frame(of:))
            )
        }
        cache.markListed(listed, epoch: spaceEpoch)
        return listed
    }

    private func removeHiddenTabs(
        pid: Int32,
        listed: [WindowItem.ID],
        listedFrames: [StackingMatcher.Frame]
    ) {
        let listedSet = Set(listed)
        let sameApp = cache.entries.filter { $0.id.pid == pid && !listedSet.contains($0.id) }
        let epochs = sameApp.map { cache.lastListedEpoch(of: $0.id).map(String.init) ?? "nil" }.joined(separator: ",")
        Self.log.debug("pid \(pid): scan listed \(listed.count), unlisted \(sameApp.count) with epochs [\(epochs)], current epoch \(self.spaceEpoch)")
        let candidates = cache.entries
            .filter { $0.id.pid == pid && !listedSet.contains($0.id) && cache.lastListedEpoch(of: $0.id) == spaceEpoch }
            .map { entry in
                AXUIElementSetMessagingTimeout(entry.element, Self.messagingTimeout)
                return TabDetector.Candidate(
                    id: entry.id,
                    frame: Self.frame(of: entry.element),
                    lastListedEpoch: cache.lastListedEpoch(of: entry.id),
                    isMinimized: Self.attribute(entry.element, kAXMinimizedAttribute) ?? false
                )
            }
        guard !candidates.isEmpty else { return }

        let hidden = TabDetector.hiddenTabs(
            candidates: candidates,
            listedFrames: listedFrames,
            currentEpoch: spaceEpoch
        )
        if !hidden.isEmpty {
            Self.log.debug("pid \(pid): \(hidden.count) window(s) became background tabs (epoch \(self.spaceEpoch))")
        }
        cache.remove(hidden)
        windowRecency.retain(only: Set(cache.entries.map(\.id)))
    }

    /// Marks the focused window of an app as the most recently used.
    private func touchFocusedWindow(of app: NSRunningApplication?) {
        guard let app, app.activationPolicy == .regular else { return }
        let pid = app.processIdentifier
        guard let focused: AXUIElement = Self.attribute(Self.appElement(pid), kAXFocusedWindowAttribute) else { return }
        AXUIElementSetMessagingTimeout(focused, Self.messagingTimeout)
        guard WindowOrdering.isSwitchable(subrole: Self.attribute(focused, kAXSubroleAttribute)) else { return }

        let id = cache.merge([focused], pid: pid)[0]
        windowRecency.didFocus(id)
    }

    private func handle(
        _ event: WindowEventObserver.Event,
        pid: Int32
    ) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        switch event {
        case .windowCreated(let window):
            AXUIElementSetMessagingTimeout(window, Self.messagingTimeout)
            if WindowOrdering.isSwitchable(subrole: Self.attribute(window, kAXSubroleAttribute)) {
                cache.merge([window], pid: pid)
            }
        case .focusChanged:
            // A background app moving focus (e.g. after closing a window) is not the user switching to it.
            guard app.isActive else { return }
            Self.log.debug("pid \(pid): focus changed (epoch \(self.spaceEpoch))")
            touchFocusedWindow(of: app)
            // Switching tabs moves focus; reading again drops the tab that went to the background. The wait lets a Space change notification, which can come right after, land first.
            afterSettling { provider in
                provider.scan(app)
            }
        }
    }

    /// Starts the app recency order from the on-screen stacking order, so apps whose windows were never seen focused are still ordered sensibly right after launch.
    private func seedRecencyFromScreenOrder() {
        var frontToBack: [Int32] = []
        for window in Self.screenWindows() where !frontToBack.contains(window.pid) {
            frontToBack.append(window.pid)
        }

        frontToBack.reversed().forEach { recency.didActivate($0) }
        if let frontmost = NSWorkspace.shared.frontmostApplication {
            recency.didActivate(frontmost.processIdentifier)
        }
    }

    private func observeWorkspace() {
        let center = NSWorkspace.shared.notificationCenter

        observers.append(
            center.addObserver(
                forName: NSWorkspace.didActivateApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                // Panook activates itself during a session; querying its own process from the main thread would block.
                guard let pid = Self.pid(from: notification),
                      pid != ProcessInfo.processInfo.processIdentifier else { return }
                MainActor.assumeIsolated {
                    self?.recency.didActivate(pid)
                    self?.afterSettling { provider in
                        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
                        provider.scan(app)
                        provider.touchFocusedWindow(of: app)
                    }
                }
            }
        )

        observers.append(
            center.addObserver(
                forName: NSWorkspace.activeSpaceDidChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.spaceEpoch += 1
                    Self.log.debug("Space changed (epoch \(self?.spaceEpoch ?? -1))")
                    self?.afterSettling { provider in
                        provider.scanCurrentSpace()
                        provider.touchFocusedWindow(of: NSWorkspace.shared.frontmostApplication)
                    }
                }
            }
        )

        observers.append(
            center.addObserver(
                forName: NSWorkspace.didLaunchApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                guard let pid = Self.pid(from: notification) else { return }
                MainActor.assumeIsolated {
                    self?.observeLaunchedApp(pid)
                }
            }
        )

        observers.append(
            center.addObserver(
                forName: NSWorkspace.didTerminateApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                guard let pid = Self.pid(from: notification) else { return }
                MainActor.assumeIsolated {
                    self?.events.stopObserving(pid)
                    self?.recency.didTerminate(pid)
                    self?.cache.removeApps(notIn: Set(Self.switchableApps().map(\.processIdentifier)))
                }
            }
        )
    }

    private func startWindowEvents() {
        events.onEvent = { [weak self] pid, event in
            self?.handle(event, pid: pid)
        }
        observeWindowEvents()
    }

    /// A just-launched app may not answer Accessibility yet; tries once after a short wait and again a bit later.
    private func observeLaunchedApp(_ pid: Int32) {
        Task { @MainActor [weak self] in
            for _ in 0..<2 {
                try? await Task.sleep(for: Self.launchDelay)
                guard let self,
                      let app = NSRunningApplication(processIdentifier: pid),
                      app.activationPolicy == .regular else { return }
                if self.events.observe(pid) {
                    self.discoverAllSpaces([app])
                    return
                }
            }
        }
    }

    private func afterSettling(_ work: @escaping @MainActor (WindowProvider) -> Void) {
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.settleDelay)
            guard let self else { return }
            work(self)
        }
    }

    // MARK: - Private Methods (Accessibility helpers)

    private static func switchableApps() -> [NSRunningApplication] {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        return NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier != ownPID
        }
    }

    private static func appElement(_ pid: Int32) -> AXUIElement {
        let element = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(element, messagingTimeout)
        return element
    }

    private static func attribute<T>(_ element: AXUIElement, _ name: String) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value as? T
    }

    /// A closed window answers with `invalidUIElement`; other errors (such as a timeout) keep it.
    private static func isClosed(_ element: AXUIElement) -> Bool {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &value) == .invalidUIElement
    }

    private static func frame(of window: AXUIElement) -> StackingMatcher.Frame? {
        guard let positionValue: AXValue = attribute(window, kAXPositionAttribute),
              let sizeValue: AXValue = attribute(window, kAXSizeAttribute) else { return nil }
        var position = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(positionValue, .cgPoint, &position),
              AXValueGetValue(sizeValue, .cgSize, &size) else { return nil }
        return StackingMatcher.Frame(
            x: position.x,
            y: position.y,
            width: size.width,
            height: size.height
        )
    }

    /// Builds the row of a window: the title after the user's title rules; Safari rows also get the site and the profile icon.
    private static func item(
        for entry: WindowCache.Entry,
        app: NSRunningApplication,
        rules: TitleRules
    ) -> WindowItem {
        let appName = name(of: app)
        let title = rules.apply(
            to: attribute(entry.element, kAXTitleAttribute) ?? "",
            appName: appName,
            bundleIdentifier: app.bundleIdentifier
        )
        var detail: String?
        var symbolName: String?

        if app.bundleIdentifier == SafariWindowReader.bundleIdentifier {
            let details = SafariWindowReader.details(of: entry.element)
            detail = TitleFormatter.domain(of: details.address)
            symbolName = details.profileSymbol
        }

        return WindowItem(
            id: entry.id,
            appName: appName,
            title: title,
            isMinimized: attribute(entry.element, kAXMinimizedAttribute) ?? false,
            detail: detail,
            symbolName: symbolName
        )
    }

    /// Display name of an app, never empty, so a row is always identifiable.
    private static func name(of app: NSRunningApplication) -> String {
        app.localizedName ?? app.bundleIdentifier ?? app.executableURL?.lastPathComponent ?? "pid \(app.processIdentifier)"
    }

    /// Normal-level on-screen windows, front to back. Owner process ids and bounds need no Screen Recording permission (window titles would).
    private static func screenWindows() -> [StackingMatcher.ScreenWindow] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let info = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else { return [] }

        return info.compactMap { window in
            guard (window[kCGWindowLayer as String] as? Int) == 0,
                  let pid = window[kCGWindowOwnerPID as String] as? Int32,
                  let boundsInfo = window[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsInfo) else { return nil }
            return StackingMatcher.ScreenWindow(
                pid: pid,
                frame: StackingMatcher.Frame(
                    x: bounds.origin.x,
                    y: bounds.origin.y,
                    width: bounds.width,
                    height: bounds.height
                )
            )
        }
    }

    nonisolated private static func pid(from notification: Notification) -> Int32? {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        return app?.processIdentifier
    }
}
