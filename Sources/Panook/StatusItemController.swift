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

    // MARK: - Internal Variables

    /// Called when "About Panook" is chosen.
    var onAbout: (() -> Void)?

    /// Called when "Replace ⌘Tab" is toggled.
    var onToggleCommandTab: (() -> Void)?

    /// Whether Cmd+Tab replaces the system switcher; the menu shows the shortcut in use.
    var usesCommandTab = false {
        didSet { rebuildMenu() }
    }

    /// Called when "Rename Windows…" is chosen.
    var onRename: (() -> Void)?

    /// Whether Option+Tab could be registered; the menu says so when it could not.
    var isShortcutAvailable = true {
        didSet { rebuildMenu() }
    }

    // MARK: - Internal Methods

    /// Rebuilds the menu so it reflects the current state (e.g. permission granted).
    func refresh() {
        rebuildMenu()
        statusItem.button?.appearsDisabled = !permission.isGranted
    }

    // MARK: - Private Methods

    private func configureButton() {
        statusItem.button?.image = StatusIcon.make()
        statusItem.button?.toolTip = "Panook"
        statusItem.button?.appearsDisabled = !permission.isGranted
    }

    private func rebuildMenu() {
        menu.removeAllItems()

        let aboutItem = NSMenuItem(
            title: "About Panook",
            action: #selector(showAbout),
            keyEquivalent: ""
        )
        aboutItem.target = self
        menu.addItem(aboutItem)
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

        let shortcutItem = NSMenuItem(
            title: isShortcutAvailable ? "Switch Windows" : "Shortcut In Use by Another App",
            action: nil,
            keyEquivalent: "\t"
        )
        shortcutItem.keyEquivalentModifierMask = usesCommandTab ? .command : .option
        shortcutItem.isEnabled = false
        menu.addItem(shortcutItem)

        let commandTabItem = NSMenuItem(
            title: "Replace ⌘Tab",
            action: #selector(toggleCommandTab),
            keyEquivalent: ""
        )
        commandTabItem.target = self
        commandTabItem.state = usesCommandTab ? .on : .off
        commandTabItem.isEnabled = permission.isGranted
        commandTabItem.toolTip = "Use Cmd+Tab for Panook instead of Option+Tab. Panook then watches key presses to catch Cmd+Tab; every other key passes through."
        menu.addItem(commandTabItem)

        let renameItem = NSMenuItem(
            title: "Rename Windows…",
            action: #selector(renameWindows),
            keyEquivalent: ""
        )
        renameItem.target = self
        renameItem.isEnabled = permission.isGranted
        menu.addItem(renameItem)

        menu.addItem(.separator())

        let loginItem = NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        )
        loginItem.target = self
        loginItem.state = LaunchAtLogin.isEnabled ? .on : .off
        menu.addItem(loginItem)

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

    @objc private func showAbout() {
        onAbout?()
    }

    @objc private func toggleCommandTab() {
        onToggleCommandTab?()
    }

    @objc private func renameWindows() {
        onRename?()
    }

    @objc private func toggleLaunchAtLogin() {
        LaunchAtLogin.setEnabled(!LaunchAtLogin.isEnabled)
        rebuildMenu()
    }
}
