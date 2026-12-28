//
//  SwitcherPanel.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit

/// The floating list of windows: app icon, window title and app name, one row per window.
@MainActor
final class SwitcherPanel: NSPanel {

    // MARK: - Internal Variables

    struct Row {
        let title: String
        let appName: String
        let detail: String?
        let symbolName: String?
        let icon: NSImage?
        let isMinimized: Bool
    }

    /// Called when a row is clicked.
    var onClickRow: ((Int) -> Void)?

    override var canBecomeKey: Bool { true }

    // MARK: - Static Private Variables

    private static let width: CGFloat = 560
    private static let rowHeight: CGFloat = 34
    private static let maxVisibleRows = 12
    private static let padding: CGFloat = 8

    // MARK: - Private Variables

    private let tableView = NSTableView()
    private let scrollView = NSScrollView()
    private var rows: [Row] = []

    // MARK: - Life Cycle

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless],
            backing: .buffered,
            defer: true
        )
        level = .popUpMenu
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        configureContent()
    }

    // MARK: - Internal Methods

    /// Replaces the rows, highlights one and centers the panel on the screen under the mouse.
    func show(
        rows: [Row],
        selectedRow: Int?
    ) {
        self.rows = rows
        tableView.reloadData()
        select(selectedRow)
        resizeAndCenter()
        makeKeyAndOrderFront(nil)
    }

    func select(_ row: Int?) {
        guard let row, rows.indices.contains(row) else {
            tableView.deselectAll(nil)
            return
        }
        tableView.selectRowIndexes(
            IndexSet(integer: row),
            byExtendingSelection: false
        )
        tableView.scrollRowToVisible(row)
    }

    // MARK: - Private Methods

    private func configureContent() {
        let background = NSVisualEffectView()
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 12
        background.layer?.masksToBounds = true

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("window"))
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.rowHeight = Self.rowHeight
        tableView.intercellSpacing = .zero
        tableView.backgroundColor = .clear
        tableView.style = .plain
        tableView.focusRingType = .none
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.action = #selector(rowClicked)

        scrollView.documentView = tableView
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        background.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: Self.padding),
            scrollView.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -Self.padding),
            scrollView.topAnchor.constraint(equalTo: background.topAnchor, constant: Self.padding),
            scrollView.bottomAnchor.constraint(equalTo: background.bottomAnchor, constant: -Self.padding)
        ])
        contentView = background
    }

    private func resizeAndCenter() {
        let visibleRows = CGFloat(min(max(rows.count, 1), Self.maxVisibleRows))
        let size = NSSize(
            width: Self.width,
            height: visibleRows * Self.rowHeight + Self.padding * 2
        )
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? .zero
        let origin = NSPoint(
            x: visible.midX - size.width / 2,
            y: visible.midY - size.height / 2
        )
        setFrame(
            NSRect(origin: origin, size: size),
            display: true
        )
    }

    @objc private func rowClicked() {
        let row = tableView.clickedRow
        guard rows.indices.contains(row) else { return }
        onClickRow?(row)
    }
}

// MARK: - NSTableViewDataSource

extension SwitcherPanel: NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        rows.count
    }
}

// MARK: - NSTableViewDelegate

extension SwitcherPanel: NSTableViewDelegate {
    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        EmphasizedRowView()
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = tableView.makeView(withIdentifier: WindowCellView.identifier, owner: nil) as? WindowCellView ?? WindowCellView()
        cell.configure(with: rows[row])
        return cell
    }
}

// MARK: - EmphasizedRowView

/// Keeps the selection in the accent color even though the table never becomes first responder.
private final class EmphasizedRowView: NSTableRowView {
    override var isEmphasized: Bool {
        get { true }
        set {}
    }
}

// MARK: - WindowCellView

/// One row: app icon, window title and, on the right, the app name.
private final class WindowCellView: NSTableCellView {

    // MARK: - Static Public Variables

    static let identifier = NSUserInterfaceItemIdentifier("WindowCellView")

    // MARK: - Private Variables

    private let iconView = NSImageView()
    private let titleField = NSTextField(labelWithString: "")
    private let symbolView = NSImageView()
    private let appField = NSTextField(labelWithString: "")

    // MARK: - Life Cycle

    init() {
        super.init(frame: .zero)
        identifier = Self.identifier

        iconView.imageScaling = .scaleProportionallyUpOrDown
        titleField.font = .systemFont(ofSize: 14)
        titleField.lineBreakMode = .byTruncatingMiddle
        titleField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        appField.font = .systemFont(ofSize: 12)
        appField.textColor = .secondaryLabelColor
        appField.lineBreakMode = .byTruncatingTail
        appField.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        symbolView.contentTintColor = .secondaryLabelColor
        symbolView.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 11, weight: .regular)

        let stack = NSStackView(views: [iconView, titleField, symbolView, appField])
        stack.orientation = .horizontal
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(
            top: 0,
            left: 8,
            bottom: 0,
            right: 8
        )
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 22),
            iconView.heightAnchor.constraint(equalToConstant: 22),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        nil
    }

    // MARK: - Internal Methods

    func configure(with row: SwitcherPanel.Row) {
        iconView.image = row.icon
        iconView.alphaValue = row.isMinimized ? 0.5 : 1
        titleField.stringValue = row.title
        titleField.textColor = row.isMinimized ? .secondaryLabelColor : .labelColor
        let parts = [row.appName, row.detail, row.isMinimized ? String(localized: "minimized") : nil].compactMap { $0 }
        appField.stringValue = parts.joined(separator: " · ")

        let symbol = row.symbolName.flatMap {
            NSImage(
                systemSymbolName: $0,
                accessibilityDescription: String(localized: "Profile")
            )
        }
        symbolView.image = symbol
        symbolView.isHidden = symbol == nil
    }
}
