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
    private let provider = WindowProvider()
    private var statusItemController: StatusItemController?
    private var switcher: SwitcherController?
    private var hotKey: HotKey?
    private var renameController: RenameWindowController?

    // MARK: - Public Methods

    func applicationDidFinishLaunching(_ notification: Notification) {
        let statusItemController = StatusItemController(permission: permission)
        self.statusItemController = statusItemController

        permission.onChange = { [weak statusItemController, provider] granted in
            statusItemController?.refresh()
            // Observers cannot be created without the permission; start them as soon as it is granted.
            if granted {
                provider.observeWindowEvents()
            }
        }
        if !permission.isGranted {
            permission.request()
        }

        let switcher = SwitcherController(
            provider: provider,
            permission: permission
        )
        self.switcher = switcher
        let hotKey = HotKey { [weak switcher] action in
            switcher?.handle(action)
        }
        self.hotKey = hotKey
        statusItemController.isShortcutAvailable = hotKey.isAvailable

        let renameController = RenameWindowController(provider: provider)
        self.renameController = renameController
        statusItemController.onRename = { [weak renameController] in
            renameController?.show()
        }
    }
}
