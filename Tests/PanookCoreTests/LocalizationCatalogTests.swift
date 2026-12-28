//
//  LocalizationCatalogTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import Foundation
import XCTest

/// Checks `Resources/Localizable.xcstrings`, which the app build compiles into the bundle, so no language ships with a missing text.
final class LocalizationCatalogTests: XCTestCase {

    // MARK: - Private Variables

    /// The languages Panook ships, besides English (the keys); keep in step with `CFBundleLocalizations` in `Resources/Info.plist`.
    private let languages = ["pt-BR", "es", "fr", "de", "it", "ja", "ko", "zh-Hans", "zh-Hant"]

    private var root: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    // MARK: - Public Methods

    func testeEveryTextIsTranslatedIntoEveryLanguage() throws {
        let strings = try catalogStrings()
        XCTAssertFalse(strings.isEmpty)

        for (key, entry) in strings {
            let localizations = (entry as? [String: Any])?["localizations"] as? [String: Any] ?? [:]
            for language in languages {
                XCTAssertNotNil(localizations[language], "\"\(key)\" has no \(language) translation")
            }
        }
    }

    func testeTranslationsKeepFormatSpecifiers() throws {
        for (key, entry) in try catalogStrings() {
            let specifiers = Self.specifiers(in: key)
            let localizations = (entry as? [String: Any])?["localizations"] as? [String: Any] ?? [:]
            for (language, localization) in localizations {
                for value in Self.values(in: localization) {
                    XCTAssertEqual(Self.specifiers(in: value), specifiers, "\"\(key)\" in \(language): \"\(value)\"")
                }
            }
        }
    }

    func testeInfoPlistListsTheSameLanguages() throws {
        let data = try Data(contentsOf: root.appendingPathComponent("Resources/Info.plist"))
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        let declared = plist?["CFBundleLocalizations"] as? [String] ?? []

        XCTAssertEqual(Set(declared), Set(["en"] + languages))
    }

    // MARK: - Private Methods

    private func catalogStrings() throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent("Resources/Localizable.xcstrings"))
        let catalog = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        return catalog?["strings"] as? [String: Any] ?? [:]
    }

    /// Every text of a localization: the plain value, or each plural form.
    private static func values(in localization: Any) -> [String] {
        guard let localization = localization as? [String: Any] else { return [] }
        if let unit = localization["stringUnit"] as? [String: Any], let value = unit["value"] as? String {
            return [value]
        }
        let plural = (localization["variations"] as? [String: Any])?["plural"] as? [String: Any] ?? [:]
        return plural.values.flatMap(values(in:))
    }

    private static func specifiers(in text: String) -> [String] {
        let expression = try? NSRegularExpression(pattern: "%(lld|@)")
        let range = NSRange(text.startIndex..., in: text)
        return expression?.matches(in: text, range: range).compactMap { Range($0.range, in: text).map { String(text[$0]) } } ?? []
    }
}
