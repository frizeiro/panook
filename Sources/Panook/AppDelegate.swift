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

    // MARK: - Static Private Variables

    /// Preference: replace the system Cmd+Tab instead of using Option+Tab.
    private static let commandTabKey = "ReplaceCommandTab"

    /// Preference: find windows on every Space with the private lookup (on by default).
    private static let allSpacesKey = "FindWindowsOnAllSpaces"

    // MARK: - Private Variables

    private let permission = AccessibilityPermission()
    private let titleRules = TitleRulesFile()
    private lazy var provider: WindowProvider = {
        UserDefaults.standard.register(defaults: [Self.allSpacesKey: true])
        return WindowProvider(
            titleRules: titleRules,
            findsAllSpaces: UserDefaults.standard.bool(forKey: Self.allSpacesKey)
        )
    }()
    private var statusItemController: StatusItemController?
    private var switcher: SwitcherController?
    private var hotKey: HotKey?
    private var commandTab: CommandTabInterceptor?
    private var renameController: RenameWindowController?
    private let aboutController = AboutWindowController()

    // MARK: - Public Methods

    func applicationDidFinishLaunching(_ notification: Notification) {
        let statusItemController = StatusItemController(permission: permission)
        self.statusItemController = statusItemController

        permission.onChange = { [weak self, provider] granted in
            self?.statusItemController?.refresh()
            // Observers and the Cmd+Tab tap cannot be created without the permission; start them as soon as it is granted.
            if granted {
                provider.observeWindowEvents()
                self?.applyShortcut()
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
        commandTab = CommandTabInterceptor { [weak switcher] action in
            switcher?.handle(action)
        }
        applyShortcut()

        statusItemController.onToggleCommandTab = { [weak self] in
            let defaults = UserDefaults.standard
            defaults.set(!defaults.bool(forKey: Self.commandTabKey), forKey: Self.commandTabKey)
            self?.applyShortcut()
        }

        let renameController = RenameWindowController(provider: provider)
        self.renameController = renameController
        statusItemController.onRename = { [weak renameController] in
            renameController?.show()
        }
        statusItemController.onAbout = { [aboutController] in
            aboutController.show()
        }
        statusItemController.findsAllSpaces = { [provider] in
            provider.findsAllSpaces
        }
        statusItemController.isLimitedMode = { [provider] in
            provider.isLimitedMode
        }
        statusItemController.onToggleAllSpaces = { [provider] in
            provider.findsAllSpaces.toggle()
            UserDefaults.standard.set(provider.findsAllSpaces, forKey: Self.allSpacesKey)
        }
        statusItemController.onEditTitleRules = { [titleRules] in
            titleRules.open()
        }
        statusItemController.titleRulesProblem = { [titleRules] in
            titleRules.reloadIfChanged()
            return titleRules.problem
        }
    }

    // MARK: - Private Methods

    /// Uses Cmd+Tab when the preference is on and the event tap can be installed; otherwise Option+Tab.
    private func applyShortcut() {
        guard let switcher, let statusItemController, let commandTab else { return }

        if UserDefaults.standard.bool(forKey: Self.commandTabKey), commandTab.start() {
            hotKey = nil
            switcher.holdModifier = .command
            statusItemController.usesCommandTab = true
            statusItemController.isShortcutAvailable = true
            return
        }

        commandTab.stop()
        if hotKey == nil {
            hotKey = HotKey { [weak switcher] action in
                switcher.map { $0.handle(action) }
            }
        }
        switcher.holdModifier = .option
        statusItemController.usesCommandTab = false
        statusItemController.isShortcutAvailable = hotKey?.isAvailable ?? false
    }
}
