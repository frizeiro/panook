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

    // MARK: - Life Cycle

    override init() {
        super.init()
        configureButton()
        rebuildMenu()
        statusItem.menu = menu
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

        let quitItem = NSMenuItem(
            title: "Quit Panook",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quitItem)
    }
}
