//
//  TitleRulesFile.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import PanookCore

/// The user's title rules file, `~/Library/Application Support/Panook/rules.json`.
///
/// Created with the default rules the first time it is needed. It is read again only when its modification date changes, checked once per switcher session, so editing it needs no restart and nothing runs while Panook is idle.
@MainActor
final class TitleRulesFile {

    // MARK: - Private Variables

    private let url: URL
    private var loadedModificationDate: Date?

    // MARK: - Life Cycle

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        url = support.appendingPathComponent("Panook/rules.json")
        rules = TitleRules(rules: TitleRules.defaults)
        reloadIfChanged()
    }

    // MARK: - Internal Variables

    /// Rules in use: the last version of the file that could be read, or the defaults.
    private(set) var rules: TitleRules

    /// What is wrong with the file, for the menu; `nil` when every rule is in use.
    private(set) var problem: String?

    // MARK: - Internal Methods

    /// Reads the file again if it changed since the last read. A file that cannot be read keeps the previous rules.
    func reloadIfChanged() {
        createIfMissing()
        let modificationDate = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
        guard modificationDate == nil || modificationDate != loadedModificationDate else { return }
        loadedModificationDate = modificationDate

        do {
            rules = try TitleRules(data: Data(contentsOf: url))
            let invalid = rules.invalidRules.count
            problem = invalid == 0 ? nil : String(localized: "\(invalid) Title Rules Ignored (Invalid Regex)")
        } catch {
            problem = String(localized: "Title Rules File Could Not Be Read")
        }
    }

    /// Opens the file in the app the user chose for JSON files, or in TextEdit when there is none.
    func open() {
        createIfMissing()
        let workspace = NSWorkspace.shared
        if workspace.urlForApplication(toOpen: url) != nil {
            workspace.open(url)
        } else if let textEdit = workspace.urlForApplication(withBundleIdentifier: "com.apple.TextEdit") {
            workspace.open(
                [url],
                withApplicationAt: textEdit,
                configuration: NSWorkspace.OpenConfiguration()
            )
        }
    }

    // MARK: - Private Methods

    private func createIfMissing() {
        let fileManager = FileManager.default
        guard !fileManager.fileExists(atPath: url.path) else { return }
        try? fileManager.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? TitleRules.fileData(for: TitleRules.defaults).write(to: url, options: .atomic)
    }
}
