//
//  AboutWindowController.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit

/// The classic About window: icon, name, tagline, version, the meaning of the name, links and copyright.
@MainActor
final class AboutWindowController {

    // MARK: - Static Private Variables

    private static let repositoryURL = URL(string: "https://github.com/frizeiro/panook")
    private static let licenseURL = URL(string: "https://github.com/frizeiro/panook/blob/main/LICENSE")

    // MARK: - Private Variables

    private var window: NSWindow?

    // MARK: - Internal Methods

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        window.center()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    // MARK: - Private Methods

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 400),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        let content = makeContent()
        window.contentView = content
        // Size the window to its content instead of a fixed height.
        content.layoutSubtreeIfNeeded()
        window.setContentSize(content.fittingSize)
        return window
    }

    private func makeContent() -> NSView {
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyUpOrDown

        let name = label("Panook", size: 22, weight: .bold)
        let tagline = label(String(localized: "The cozy window switcher for macOS"), size: 13)
        let version = label(Self.versionText, size: 12, color: .secondaryLabelColor)

        let meaning = NSTextField(labelWithAttributedString: Self.meaningText)
        meaning.alignment = .center
        meaning.maximumNumberOfLines = 0
        meaning.preferredMaxLayoutWidth = 284

        let buttons = NSStackView(views: [
            linkButton("GitHub", url: Self.repositoryURL),
            linkButton(String(localized: "MIT License"), url: Self.licenseURL)
        ])
        buttons.spacing = 8

        let copyright = label("© 2026 Felipe Frizeiro", size: 11, color: .secondaryLabelColor)

        let stack = NSStackView(views: [icon, name, tagline, version, meaning, buttons, copyright])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 8
        stack.setCustomSpacing(4, after: icon)
        stack.setCustomSpacing(14, after: version)
        stack.setCustomSpacing(16, after: meaning)
        stack.setCustomSpacing(16, after: buttons)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let root = NSView()
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            root.widthAnchor.constraint(equalToConstant: 340),
            icon.widthAnchor.constraint(equalToConstant: 96),
            icon.heightAnchor.constraint(equalToConstant: 96),
            stack.topAnchor.constraint(equalTo: root.topAnchor, constant: 36),
            stack.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -28)
        ])
        return root
    }

    private func label(
        _ text: String,
        size: CGFloat,
        weight: NSFont.Weight = .regular,
        color: NSColor = .labelColor
    ) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: size, weight: weight)
        field.textColor = color
        field.alignment = .center
        return field
    }

    private func linkButton(
        _ title: String,
        url: URL?
    ) -> NSButton {
        let button = NSButton(title: title, target: nil, action: nil)
        button.bezelStyle = .push
        button.controlSize = .regular
        button.toolTip = url?.absoluteString
        button.target = LinkOpener.shared
        button.action = #selector(LinkOpener.open(_:))
        button.identifier = NSUserInterfaceItemIdentifier(url?.absoluteString ?? "")
        return button
    }

    /// "Version 0.1.27" from the bundle (the last number is the commit count, so the build number would only repeat it); "dev" outside an app bundle.
    private static var versionText: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
        return String(localized: "Version \(short)")
    }

    private static var meaningText: NSAttributedString {
        let regular: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12),
            .foregroundColor: NSColor.labelColor
        ]
        let bold: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor.labelColor
        ]
        let centered = NSMutableParagraphStyle()
        centered.alignment = .center
        let text = NSMutableAttributedString()
        text.append(NSAttributedString(string: "pane", attributes: bold))
        text.append(NSAttributedString(string: String(localized: " (a window) + "), attributes: regular))
        text.append(NSAttributedString(string: "nook", attributes: bold))
        text.append(NSAttributedString(string: String(localized: " (a cozy corner): where all your windows stay within reach."), attributes: regular))
        // An attributed string's own alignment wins over the field's, so center it here.
        text.addAttribute(.paragraphStyle, value: centered, range: NSRange(location: 0, length: text.length))
        return text
    }
}

// MARK: - LinkOpener

/// Opens the URL stored in a button's identifier.
@MainActor
private final class LinkOpener: NSObject {
    static let shared = LinkOpener()

    @objc func open(_ sender: NSButton) {
        guard let raw = sender.identifier?.rawValue, let url = URL(string: raw) else { return }
        NSWorkspace.shared.open(url)
    }
}
