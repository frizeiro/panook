//
//  WindowProvider.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import ApplicationServices
import PanookCore

/// Reads the switchable windows of every regular app through the Accessibility API and keeps the app recency order.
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

    // MARK: - Static Private Variables

    /// Upper bound for each accessibility call, so an unresponsive app cannot freeze the switcher.
    private static let messagingTimeout: Float = 0.25

    // MARK: - Private Variables

    private var recency = AppRecencyTracker()
    nonisolated(unsafe) private var observers: [NSObjectProtocol] = []

    // MARK: - Life Cycle

    init() {
        seedRecencyFromScreenOrder()
        observeWorkspace()
    }

    deinit {
        let center = NSWorkspace.shared.notificationCenter
        observers.forEach(center.removeObserver)
    }

    // MARK: - Internal Methods

    /// Reads all switchable windows, already in switcher order.
    func snapshot() -> Snapshot {
        var items: [WindowItem] = []
        var elements: [WindowItem.ID: AXUIElement] = [:]
        var frames: [(id: WindowItem.ID, frame: StackingMatcher.Frame)] = []
        let ownPID = ProcessInfo.processInfo.processIdentifier

        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier != ownPID
        }

        for app in apps {
            let pid = app.processIdentifier
            let appElement = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(appElement, Self.messagingTimeout)

            let windows: [AXUIElement] = attribute(appElement, kAXWindowsAttribute) ?? []
            for (index, window) in windows.enumerated() {
                let subrole: String? = attribute(window, kAXSubroleAttribute)
                guard WindowOrdering.isSwitchable(subrole: subrole) else { continue }

                let id = WindowItem.ID(
                    pid: pid,
                    index: index
                )
                let item = WindowItem(
                    id: id,
                    appName: Self.name(of: app),
                    title: attribute(window, kAXTitleAttribute) ?? "",
                    isMinimized: attribute(window, kAXMinimizedAttribute) ?? false
                )
                items.append(item)
                elements[id] = window
                if !item.isMinimized, let frame = frame(of: window) {
                    frames.append((id: id, frame: frame))
                }
            }
        }

        let stackingOrder = StackingMatcher.stackingOrder(
            windows: frames,
            screenWindows: Self.screenWindows()
        )
        return Snapshot(
            items: WindowOrdering.ordered(
                items,
                recency: recency,
                stackingOrder: stackingOrder
            ),
            elements: elements
        )
    }

    // MARK: - Private Methods

    private func attribute<T>(_ element: AXUIElement, _ name: String) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value as? T
    }

    private func frame(of window: AXUIElement) -> StackingMatcher.Frame? {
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

    /// Starts the app recency order from the on-screen stacking order, so apps whose windows cannot be matched by frame are still ordered sensibly right after launch.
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
                guard let pid = Self.pid(from: notification) else { return }
                MainActor.assumeIsolated {
                    self?.recency.didActivate(pid)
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
                    self?.recency.didTerminate(pid)
                }
            }
        )
    }

    nonisolated private static func pid(from notification: Notification) -> Int32? {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        return app?.processIdentifier
    }
}
