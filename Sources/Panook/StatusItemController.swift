//
//  StatusItemController.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit

/// Menu bar icon and its menu.
@MainActor
final class StatusItemController: NSObject {

    // MARK: - Private Variables

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private let permission: AccessibilityPermission

    // MARK: - Life Cycle

    init(permission: AccessibilityPermission) {
        self.permission = permission
        super.init()
        configureButton()
        rebuildMenu()
        statusItem.menu = menu
    }

    // MARK: - Internal Methods

    /// Rebuilds the menu so it reflects the current state (e.g. permission granted).
    func refresh() {
        rebuildMenu()
        statusItem.button?.appearsDisabled = !permission.isGranted
    }

    // MARK: - Private Methods

    private func configureButton() {
        let image = NSImage(
            systemSymbolName: "rectangle.stack",
            accessibilityDescription: "Panook"
        )
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.toolTip = "Panook"
        statusItem.button?.appearsDisabled = !permission.isGranted
    }

    private func rebuildMenu() {
        menu.removeAllItems()

        let titleItem = NSMenuItem(
            title: "Panook",
            action: nil,
            keyEquivalent: ""
        )
        titleItem.isEnabled = false
        menu.addItem(titleItem)
        menu.addItem(.separator())

        if permission.isGranted {
            let grantedItem = NSMenuItem(
                title: "Accessibility Access Granted",
                action: nil,
                keyEquivalent: ""
            )
            grantedItem.state = .on
            grantedItem.isEnabled = false
            menu.addItem(grantedItem)
        } else {
            let grantItem = NSMenuItem(
                title: "Grant Accessibility Access…",
                action: #selector(grantAccessibility),
                keyEquivalent: ""
            )
            grantItem.target = self
            menu.addItem(grantItem)
        }

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Quit Panook",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quitItem)
    }

    /// The launch-time request already lists Panook in System Settings, so here it is enough to open that pane.
    @objc private func grantAccessibility() {
        permission.openSettings()
    }
}
