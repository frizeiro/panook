//
//  TitleRulesTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class TitleRulesTests: XCTestCase {

    // MARK: - Private Variables

    private let defaults = TitleRules(rules: TitleRules.defaults)

    // MARK: - Public Methods

    func testeDefaultsDropTerminalWindowSize() {
        XCTAssertEqual(
            defaults.apply(to: "✳ build-docs — 135×35", appName: "Terminal", bundleIdentifier: "com.apple.Terminal"),
            "✳ build-docs"
        )
    }

    func testeDefaultsKeepTerminalTitleWithoutSize() {
        XCTAssertEqual(
            defaults.apply(to: "jane — zsh", appName: "Terminal", bundleIdentifier: "com.apple.Terminal"),
            "jane — zsh"
        )
    }

    func testeDefaultsShowGmailWebAppAccount() {
        XCTAssertEqual(
            defaults.apply(
                to: "Caixa de entrada (12) - jane@example.com - E-mail de example.com",
                appName: "Gmail - Work",
                bundleIdentifier: "com.apple.Safari.WebApp.1"
            ),
            "Gmail - jane@example.com"
        )
    }

    func testeDefaultsShowGmailTabAccount() {
        XCTAssertEqual(
            defaults.apply(
                to: "Reading — Inbox (3) - jane@gmail.com - Gmail",
                appName: "Safari",
                bundleIdentifier: "com.apple.Safari"
            ),
            "Gmail - jane@gmail.com"
        )
    }

    func testeDefaultsIgnoreEmailInOtherApps() {
        XCTAssertEqual(
            defaults.apply(to: "Contact jane@example.com - Slack", appName: "Slack", bundleIdentifier: "com.tinyspeck.slackmacgap"),
            "Contact jane@example.com - Slack"
        )
    }

    func testeDefaultsKeepGmailTitleWithoutEmail() {
        XCTAssertEqual(
            defaults.apply(to: "Configurações - Gmail", appName: "Gmail - Work", bundleIdentifier: nil),
            "Configurações - Gmail"
        )
    }

    func testeRuleWithoutAppAppliesToEveryApp() {
        let rules = TitleRules(rules: [TitleRules.Rule(match: "^Draft: ", replace: "")])

        XCTAssertEqual(rules.apply(to: "Draft: Notes", appName: "TextEdit", bundleIdentifier: nil), "Notes")
    }

    func testeRuleMatchesAppNameIgnoringCase() {
        let rules = TitleRules(rules: [TitleRules.Rule(app: "textedit", match: "Notes", replace: "N")])

        XCTAssertEqual(rules.apply(to: "Notes", appName: "TextEdit", bundleIdentifier: nil), "N")
        XCTAssertEqual(rules.apply(to: "Notes", appName: "Preview", bundleIdentifier: nil), "Notes")
    }

    func testeRuleMatchesBundleIdentifier() {
        let rules = TitleRules(rules: [TitleRules.Rule(app: "com.example.editor", match: "Notes", replace: "N")])

        XCTAssertEqual(rules.apply(to: "Notes", appName: "Editor", bundleIdentifier: "com.example.editor"), "N")
    }

    func testeRulesRunInOrderOnPreviousResult() {
        let rules = TitleRules(rules: [
            TitleRules.Rule(match: "a", replace: "b"),
            TitleRules.Rule(match: "b", replace: "c")
        ])

        XCTAssertEqual(rules.apply(to: "a", appName: "App", bundleIdentifier: nil), "c")
    }

    func testeCapturedGroupsGoIntoReplacement() {
        let rules = TitleRules(rules: [TitleRules.Rule(match: #"^(\w+) — (\w+)$"#, replace: "$2 · $1")])

        XCTAssertEqual(rules.apply(to: "jane — zsh", appName: "Terminal", bundleIdentifier: nil), "zsh · jane")
    }

    func testeInvalidRuleIsSkippedAndReported() {
        let invalid = TitleRules.Rule(match: "(", replace: "")
        let rules = TitleRules(rules: [invalid, TitleRules.Rule(match: "x", replace: "y")])

        XCTAssertEqual(rules.invalidRules, [invalid])
        XCTAssertEqual(rules.count, 1)
        XCTAssertEqual(rules.apply(to: "x", appName: "App", bundleIdentifier: nil), "y")
    }

    func testeFileDataRoundTripsAndIgnoresUnknownKeys() throws {
        let data = try TitleRules.fileData(for: TitleRules.defaults)
        XCTAssertEqual(try TitleRules(data: data).count, TitleRules.defaults.count)

        let withNote = Data(#"{"rules": [{"note": "mine", "match": "a", "replace": "b"}]}"#.utf8)
        XCTAssertEqual(try TitleRules(data: withNote).apply(to: "a", appName: "App", bundleIdentifier: nil), "b")
    }

    func testeMalformedFileThrows() {
        XCTAssertThrowsError(try TitleRules(data: Data("{".utf8)))
        XCTAssertThrowsError(try TitleRules(data: Data(#"{"rules": [{"match": "a"}]}"#.utf8)))
    }
}
