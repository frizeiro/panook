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

    // MARK: - Internal Methods

    /// Restores the window if minimized, activates its app and raises it above the app's other windows.
    static func focus(
        _ item: WindowItem,
        element: AXUIElement
    ) {
        guard let app = NSRunningApplication(processIdentifier: item.pid) else { return }

        if item.isMinimized {
            AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
        }
        if app.isHidden {
            app.unhide()
        }

        NSApp.yieldActivation(to: app)
        app.activate()

        AXUIElementSetAttributeValue(element, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(element, kAXRaiseAction as CFString)
    }
}
