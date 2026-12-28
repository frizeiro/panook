//
//  AppDelegate.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit

/// Entry point of the menu bar app: owns the long-lived controllers.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    // MARK: - Private Variables

    private let permission = AccessibilityPermission()
    private var statusItemController: StatusItemController?

    // MARK: - Public Methods

    func applicationDidFinishLaunching(_ notification: Notification) {
        let statusItemController = StatusItemController(permission: permission)
        self.statusItemController = statusItemController

        permission.onChange = { [weak statusItemController] _ in
            statusItemController?.refresh()
        }

        if !permission.isGranted {
            permission.request()
        }
    }
}
