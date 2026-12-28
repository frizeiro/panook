//
//  WindowEventObserver.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import ApplicationServices

/// Listens to each app's Accessibility notifications for new windows and focus changes, so the window list and order stay current without polling.
///
/// One `AXObserver` per app, delivered on the main run loop. Nothing runs while no window is created or focused.
@MainActor
final class WindowEventObserver {

    // MARK: - Internal Variables

    enum Event {
        /// A window was created; the element is the new window.
        case windowCreated(AXUIElement)
        /// The app's focused or main window changed.
        case focusChanged
    }

    /// Called on the main actor with the app's process id and what happened.
    var onEvent: ((Int32, Event) -> Void)?

    // MARK: - Static Private Variables

    private static let notifications = [
        kAXWindowCreatedNotification,
        kAXFocusedWindowChangedNotification,
        kAXMainWindowChangedNotification
    ]

    // MARK: - Private Variables

    private var observers: [Int32: AXObserver] = [:]

    // MARK: - Internal Methods

    /// Starts observing an app. Returns `false` when the app cannot be observed yet (no permission, or still launching), so the caller can try again later.
    @discardableResult
    func observe(_ pid: Int32) -> Bool {
        guard observers[pid] == nil else { return true }

        var created: AXObserver?
        guard AXObserverCreate(pid, Self.callback, &created) == .success, let observer = created else { return false }

        let appElement = AXUIElementCreateApplication(pid)
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        let added = Self.notifications.filter { name in
            AXObserverAddNotification(observer, appElement, name as CFString, refcon) == .success
        }
        guard !added.isEmpty else { return false }

        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
        observers[pid] = observer
        return true
    }

    /// Stops observing an app that quit.
    func stopObserving(_ pid: Int32) {
        guard let observer = observers.removeValue(forKey: pid) else { return }
        CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
    }

    // MARK: - Private Methods

    private func handle(
        _ notification: String,
        element: AXUIElement,
        observer: AXObserver
    ) {
        guard let pid = observers.first(where: { CFEqual($0.value, observer) })?.key else { return }
        if notification == kAXWindowCreatedNotification {
            onEvent?(pid, .windowCreated(element))
        } else {
            onEvent?(pid, .focusChanged)
        }
    }

    /// C callback for every observer; `refcon` points to the `WindowEventObserver`. Delivered on the main run loop.
    private static let callback: AXObserverCallback = { observer, element, notification, refcon in
        guard let refcon else { return }
        let name = notification as String
        // The callback already runs on the main thread; these values never leave it.
        nonisolated(unsafe) let mainObserver = observer
        nonisolated(unsafe) let mainElement = element
        nonisolated(unsafe) let mainContext = refcon
        MainActor.assumeIsolated {
            Unmanaged<WindowEventObserver>.fromOpaque(mainContext).takeUnretainedValue().handle(
                name,
                element: mainElement,
                observer: mainObserver
            )
        }
    }
}
