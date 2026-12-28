//
//  SwitcherController.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import PanookCore

/// Runs one switching session: from the first Option+Tab until Option is released, Esc is pressed or a row is clicked.
///
/// A quick tap switches straight to the previous window without showing the panel, like Cmd+Tab.
@MainActor
final class SwitcherController {

    // MARK: - Static Private Variables

    /// How long Option must stay held before the panel appears.
    private static let panelDelay: Duration = .milliseconds(150)

    /// How often the Option key is checked while a session is open.
    private static let modifierCheckInterval: TimeInterval = 0.03

    // MARK: - Private Variables

    private let provider: WindowProvider
    private let permission: AccessibilityPermission
    private let panel = SwitcherPanel()

    /// Modifier held during a session; releasing it confirms. Option for Option+Tab, Command when Cmd+Tab is replaced.
    var holdModifier: NSEvent.ModifierFlags = .option

    private var snapshot = WindowProvider.Snapshot.empty
    private var cursor = SelectionCursor(count: 0)
    private var isActive = false
    private var modifierTimer: Timer?
    private var keyMonitor: Any?
    private var showTask: Task<Void, Never>?
    private var previousApp: NSRunningApplication?
    private var hasRequestedPermission = false
    nonisolated(unsafe) private var resignObserver: NSObjectProtocol?

    // MARK: - Life Cycle

    init(
        provider: WindowProvider,
        permission: AccessibilityPermission
    ) {
        self.provider = provider
        self.permission = permission

        panel.onClickRow = { [weak self] row in
            self?.cursor.select(row)
            self?.confirm()
        }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.cancel(restoringFocus: false)
            }
        }
    }

    deinit {
        if let resignObserver {
            NotificationCenter.default.removeObserver(resignObserver)
        }
    }

    // MARK: - Internal Methods

    func handle(_ action: HotKey.Action) {
        guard permission.isGranted else {
            // Ask once per run; after that the menu shows how to grant access.
            if !hasRequestedPermission {
                hasRequestedPermission = true
                permission.request()
            }
            return
        }

        if isActive {
            move(action)
        } else {
            begin(action)
        }
    }

    // MARK: - Private Methods

    private func begin(_ action: HotKey.Action) {
        snapshot = provider.snapshot()
        guard !snapshot.items.isEmpty else { return }

        cursor = SelectionCursor(count: snapshot.items.count)
        if action == .backward {
            cursor.select(snapshot.items.count - 1)
        }
        isActive = true
        previousApp = NSWorkspace.shared.frontmostApplication

        // Being the active app lets the panel take key events and lets activation be handed to the chosen app.
        NSApp.activate()
        startWatchingModifier()
        installKeyMonitor()

        showTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.panelDelay)
            guard !Task.isCancelled else { return }
            self?.showPanel()
        }
    }

    private func move(_ action: HotKey.Action) {
        switch action {
        case .forward: cursor.next()
        case .backward: cursor.previous()
        }
        panel.select(cursor.index)
    }

    private func showPanel() {
        guard isActive else { return }
        let rows = snapshot.items.map { item in
            SwitcherPanel.Row(
                title: item.displayTitle,
                appName: item.appName,
                detail: item.detail,
                symbolName: item.symbolName,
                icon: NSRunningApplication(processIdentifier: item.pid)?.icon,
                isMinimized: item.isMinimized
            )
        }
        panel.show(
            rows: rows,
            selectedRow: cursor.index
        )
    }

    private func confirm() {
        guard isActive else { return }
        let selected = cursor.index.map { snapshot.items[$0] }
        let element = selected.flatMap { snapshot.elements[$0.id] }
        end()

        if let selected, let element {
            provider.didSwitch(to: selected.id)
            WindowFocuser.focus(
                selected,
                element: element
            )
        }
    }

    /// Closes the session without switching. With `restoringFocus`, hands activation back to the app that was in front (Esc); not when the panel lost focus because the user already clicked elsewhere.
    private func cancel(restoringFocus: Bool) {
        guard isActive else { return }
        let previousApp = previousApp
        end()

        if restoringFocus, let previousApp, !previousApp.isTerminated {
            NSApp.yieldActivation(to: previousApp)
            previousApp.activate()
        }
    }

    private func end() {
        isActive = false
        showTask?.cancel()
        showTask = nil
        modifierTimer?.invalidate()
        modifierTimer = nil
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
        }
        keyMonitor = nil
        previousApp = nil
        panel.orderOut(nil)
        snapshot = .empty
    }

    /// Releasing the held modifier confirms. `NSEvent.modifierFlags` reflects the hardware state, so this works even before the panel is key.
    private func startWatchingModifier() {
        let timer = Timer(timeInterval: Self.modifierCheckInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if !NSEvent.modifierFlags.contains(self.holdModifier) {
                    self.confirm()
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        modifierTimer = timer
    }

    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let keyCode = Int(event.keyCode)
            let handled = MainActor.assumeIsolated {
                guard let self, self.isActive else { return false }
                return self.handleKey(keyCode)
            }
            return handled ? nil : event
        }
    }

    /// Keys while the switcher is open: arrows move, Return confirms, Esc cancels.
    private func handleKey(_ keyCode: Int) -> Bool {
        switch keyCode {
        case 53:
            cancel(restoringFocus: true)
        case 36, 76:
            confirm()
        case 125, 124:
            move(.forward)
        case 126, 123:
            move(.backward)
        default:
            return false
        }
        return true
    }
}
