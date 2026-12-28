//
//  WindowFocuser.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import ApplicationServices
import PanookCore

/// Brings a chosen window to the front.
@MainActor
enum WindowFocuser {

    // MARK: - Static Private Variables

    /// Same bound as the window reading, so a hung app cannot freeze Panook while focusing.
    private static let messagingTimeout: Float = 0.25

    // MARK: - Internal Methods

    /// Restores the window if minimized, activates its app and raises it above the app's other windows.
    static func focus(
        _ item: WindowItem,
        element: AXUIElement
    ) {
        guard let app = NSRunningApplication(processIdentifier: item.pid) else { return }
        AXUIElementSetMessagingTimeout(element, Self.messagingTimeout)

        if item.isMinimized {
            AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
        }
        if app.isHidden {
            app.unhide()
        }

        NSApp.yieldActivation(to: app)
        app.activate()

        // Fallback for when cooperative activation is refused: ask the app itself to come to the front.
        let appElement = AXUIElementCreateApplication(item.pid)
        AXUIElementSetMessagingTimeout(appElement, Self.messagingTimeout)
        AXUIElementSetAttributeValue(appElement, kAXFrontmostAttribute as CFString, kCFBooleanTrue)

        AXUIElementSetAttributeValue(element, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(element, kAXRaiseAction as CFString)
    }
}
