//
//  StatusItemController.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit

/// Menu bar icon and its menu.
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {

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
        menu.delegate = self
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

    /// Called when "Find Windows on All Spaces" is toggled.
    var onToggleAllSpaces: (() -> Void)?

    /// Whether windows are looked for on every Space; asked each time the menu opens.
    var findsAllSpaces: (() -> Bool)?

    /// Whether the lookup on every Space is on but not working; asked each time the menu opens.
    var isLimitedMode: (() -> Bool)?

    /// Called when "Edit Title Rules…" is chosen.
    var onEditTitleRules: (() -> Void)?

    /// Returns what is wrong with the title rules file, if anything; asked each time the menu opens.
    var titleRulesProblem: (() -> String?)?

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

    /// Rebuilds the menu as it opens, so the title rules warning and the login state are current.
    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuildMenu()
    }

    // MARK: - Private Methods

    private func configureButton() {
        statusItem.button?.image = StatusIcon.make()
        statusItem.button?.toolTip = "Panook"
        statusItem.button?.appearsDisabled = !permission.isGranted
    }

    /// Groups, top to bottom: state (shortcut and permission), window names, preferences, About and Quit.
    private func rebuildMenu() {
        menu.removeAllItems()

        let shortcutItem = NSMenuItem(
            title: isShortcutAvailable ? String(localized: "Switch Windows") : String(localized: "Shortcut In Use by Another App"),
            action: nil,
            keyEquivalent: "\t"
        )
        shortcutItem.keyEquivalentModifierMask = usesCommandTab ? .command : .option
        shortcutItem.isEnabled = false
        menu.addItem(shortcutItem)

        if permission.isGranted {
            let grantedItem = NSMenuItem(
                title: String(localized: "Accessibility Access Granted"),
                action: nil,
                keyEquivalent: ""
            )
            grantedItem.state = .on
            grantedItem.isEnabled = false
            menu.addItem(grantedItem)
        } else {
            menu.addItem(item(String(localized: "Grant Accessibility Access…"), #selector(grantAccessibility)))
        }

        if permission.isGranted, isLimitedMode?() == true {
            let limitedItem = NSMenuItem(
                title: String(localized: "Limited Mode: Visit Each Space Once"),
                action: nil,
                keyEquivalent: ""
            )
            limitedItem.image = NSImage(
                systemSymbolName: "exclamationmark.triangle",
                accessibilityDescription: nil
            )
            limitedItem.toolTip = String(localized: "The lookup of windows on every Space is not working on this Mac. Panook lists windows of other Spaces after you visit each Space once.")
            limitedItem.isEnabled = false
            menu.addItem(limitedItem)
        }

        menu.addItem(.separator())

        let renameItem = item(String(localized: "Rename Windows…"), #selector(renameWindows))
        renameItem.isEnabled = permission.isGranted
        menu.addItem(renameItem)

        let rulesItem = item(String(localized: "Edit Title Rules…"), #selector(editTitleRules))
        rulesItem.toolTip = String(localized: "Find-and-replace rules (regular expressions) for window titles, in a JSON file. Changes apply the next time the switcher opens.")
        menu.addItem(rulesItem)

        if let problem = titleRulesProblem?() {
            let problemItem = NSMenuItem(
                title: problem,
                action: nil,
                keyEquivalent: ""
            )
            problemItem.image = NSImage(
                systemSymbolName: "exclamationmark.triangle",
                accessibilityDescription: nil
            )
            problemItem.isEnabled = false
            menu.addItem(problemItem)
        }

        menu.addItem(.separator())

        let commandTabItem = item(String(localized: "Replace ⌘Tab"), #selector(toggleCommandTab))
        commandTabItem.state = usesCommandTab ? .on : .off
        commandTabItem.isEnabled = permission.isGranted
        commandTabItem.toolTip = String(localized: "Use Cmd+Tab for Panook instead of Option+Tab. Panook then watches key presses to catch Cmd+Tab; every other key passes through.")
        menu.addItem(commandTabItem)

        let allSpacesItem = item(String(localized: "Find Windows on All Spaces"), #selector(toggleAllSpaces))
        allSpacesItem.state = findsAllSpaces?() == true ? .on : .off
        allSpacesItem.isEnabled = permission.isGranted
        allSpacesItem.toolTip = String(localized: "Uses an undocumented macOS function to find windows on every Space right away. When off, or when it stops working, Panook lists windows of other Spaces after you visit each Space once.")
        menu.addItem(allSpacesItem)

        let loginItem = item(String(localized: "Launch at Login"), #selector(toggleLaunchAtLogin))
        loginItem.state = LaunchAtLogin.isEnabled ? .on : .off
        menu.addItem(loginItem)

        menu.addItem(.separator())

        menu.addItem(item(String(localized: "About Panook"), #selector(showAbout)))
        menu.addItem(
            NSMenuItem(
                title: String(localized: "Quit Panook"),
                action: #selector(NSApplication.terminate(_:)),
                keyEquivalent: "q"
            )
        )
    }

    /// A menu item whose action is handled here.
    private func item(
        _ title: String,
        _ action: Selector
    ) -> NSMenuItem {
        let item = NSMenuItem(
            title: title,
            action: action,
            keyEquivalent: ""
        )
        item.target = self
        return item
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

    @objc private func toggleAllSpaces() {
        onToggleAllSpaces?()
    }

    @objc private func editTitleRules() {
        onEditTitleRules?()
    }

    @objc private func toggleLaunchAtLogin() {
        LaunchAtLogin.setEnabled(!LaunchAtLogin.isEnabled)
        rebuildMenu()
    }
}
