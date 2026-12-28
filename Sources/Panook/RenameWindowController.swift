//
//  RenameWindowController.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import PanookCore

/// The "Rename Windows" window: every known window with a field for a name shown in the switcher instead of its title.
///
/// Names apply as they are typed and last as long as the window exists.
@MainActor
final class RenameWindowController: NSObject {

    // MARK: - Static Private Variables

    private static let size = NSSize(
        width: 620,
        height: 460
    )

    // MARK: - Private Variables

    private let provider: WindowProvider
    private var window: NSWindow?
    private var idsByField: [ObjectIdentifier: WindowItem.ID] = [:]

    // MARK: - Life Cycle

    init(provider: WindowProvider) {
        self.provider = provider
        super.init()
    }

    // MARK: - Internal Methods

    /// Shows the window with the windows known right now.
    func show() {
        let window = window ?? makeWindow()
        self.window = window
        window.contentView = makeContent(items: provider.snapshot().items)
        window.center()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    // MARK: - Private Methods

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: Self.size),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = String(localized: "Rename Windows")
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(
            width: 480,
            height: 240
        )
        return window
    }

    private func makeContent(items: [WindowItem]) -> NSView {
        idsByField = [:]

        let hint = NSTextField(wrappingLabelWithString: String(localized: "Names replace window titles in the switcher and last until the window is closed or Panook restarts. Leave a field empty to use the title again."))
        hint.textColor = .secondaryLabelColor
        hint.font = .systemFont(ofSize: 12)

        let rows = items.map(makeRow)
        let list = NSStackView(views: rows)
        list.orientation = .vertical
        list.alignment = .leading
        list.spacing = 10
        list.translatesAutoresizingMaskIntoConstraints = false
        // Every row spans the full width, so the name fields line up on the right.
        rows.forEach { $0.widthAnchor.constraint(equalTo: list.widthAnchor).isActive = true }

        let document = FlippedView()
        document.translatesAutoresizingMaskIntoConstraints = false
        document.addSubview(list)

        let scrollView = NSScrollView()
        scrollView.documentView = document
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        let root = NSView()
        hint.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(hint)
        root.addSubview(scrollView)

        NSLayoutConstraint.activate([
            hint.topAnchor.constraint(equalTo: root.topAnchor, constant: 16),
            hint.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 16),
            hint.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -16),
            scrollView.topAnchor.constraint(equalTo: hint.bottomAnchor, constant: 12),
            scrollView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            document.widthAnchor.constraint(equalTo: scrollView.contentView.widthAnchor),
            list.topAnchor.constraint(equalTo: document.topAnchor, constant: 4),
            list.leadingAnchor.constraint(equalTo: document.leadingAnchor, constant: 16),
            list.trailingAnchor.constraint(equalTo: document.trailingAnchor, constant: -16),
            list.bottomAnchor.constraint(equalTo: document.bottomAnchor, constant: -16)
        ])
        return root
    }

    private func makeRow(for item: WindowItem) -> NSView {
        let icon = NSImageView()
        icon.image = NSRunningApplication(processIdentifier: item.pid)?.icon
        icon.imageScaling = .scaleProportionallyUpOrDown

        let title = NSTextField(labelWithString: item.title.isEmpty ? item.appName : item.title)
        title.font = .systemFont(ofSize: 13)
        title.lineBreakMode = .byTruncatingMiddle
        title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let subtitle = NSTextField(labelWithString: [item.appName, item.detail].compactMap { $0 }.joined(separator: " · "))
        subtitle.font = .systemFont(ofSize: 11)
        subtitle.textColor = .secondaryLabelColor
        subtitle.lineBreakMode = .byTruncatingTail

        let labels = NSStackView(views: [title, subtitle])
        labels.orientation = .vertical
        labels.alignment = .leading
        labels.spacing = 1
        labels.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        labels.setHuggingPriority(.defaultLow, for: .horizontal)
        subtitle.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let field = NSTextField(string: item.customName ?? "")
        field.placeholderString = String(localized: "Name")
        field.bezelStyle = .roundedBezel
        field.lineBreakMode = .byTruncatingTail
        field.delegate = self
        field.setContentHuggingPriority(.required, for: .horizontal)
        idsByField[ObjectIdentifier(field)] = item.id

        let row = NSStackView(views: [icon, labels, field])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 10
        row.distribution = .fill
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 24),
            icon.heightAnchor.constraint(equalToConstant: 24),
            field.widthAnchor.constraint(equalToConstant: 200)
        ])
        return row
    }
}

// MARK: - NSTextFieldDelegate

extension RenameWindowController: NSTextFieldDelegate {
    func controlTextDidChange(_ notification: Notification) {
        guard let field = notification.object as? NSTextField,
              let id = idsByField[ObjectIdentifier(field)] else { return }
        provider.setName(field.stringValue, for: id)
    }
}

// MARK: - FlippedView

/// Lays the list out from the top inside the scroll view.
private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
