//
//  TitleFormatterTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class TitleFormatterTests: XCTestCase {

    // MARK: - Public Methods

    func testeTerminalTitleDropsWindowSize() {
        XCTAssertEqual(TitleFormatter.terminalTitle("✳ build-docs — 135×35"), "✳ build-docs")
    }

    func testeTerminalTitleKeepsTitleWithoutSize() {
        XCTAssertEqual(TitleFormatter.terminalTitle("frizeiro — zsh"), "frizeiro — zsh")
    }

    func testeGmailWebAppShowsAccount() {
        XCTAssertEqual(
            TitleFormatter.gmailTitle(
                "Caixa de entrada (694) - jane@example.com - E-mail de example.com",
                appName: "Gmail - Work"
            ),
            "Gmail - jane@example.com"
        )
    }

    func testeGmailTabShowsAccount() {
        XCTAssertEqual(
            TitleFormatter.gmailTitle(
                "Continuar — Inbox (3) - jane@gmail.com - Gmail",
                appName: "Safari"
            ),
            "Gmail - jane@gmail.com"
        )
    }

    func testeGmailRuleIgnoresOtherApps() {
        XCTAssertNil(
            TitleFormatter.gmailTitle(
                "Contact jane@example.com - Slack",
                appName: "Slack"
            )
        )
    }

    func testeGmailRuleNeedsAnEmailAddress() {
        XCTAssertNil(
            TitleFormatter.gmailTitle(
                "Configurações - Gmail",
                appName: "Gmail - Work"
            )
        )
    }

    func testeDomainDropsWww() {
        XCTAssertEqual(TitleFormatter.domain(of: "https://www.github.com/example/repo/pulls"), "github.com")
    }

    func testeDomainKeepsSubdomain() {
        XCTAssertEqual(TitleFormatter.domain(of: "https://redmine.example.com/issues/1"), "redmine.example.com")
    }

    func testeDomainIgnoresNonWebAddresses() {
        XCTAssertNil(TitleFormatter.domain(of: "file:///Users/me/doc.pdf"))
        XCTAssertNil(TitleFormatter.domain(of: "busca qualquer"))
        XCTAssertNil(TitleFormatter.domain(of: nil))
    }

    func testeIdentifierValueReadsQueryStyleIdentifier() {
        let identifier = "TabGroupPickerButton?TabGroup=Continuar&Icon=building.2.fill"

        XCTAssertEqual(TitleFormatter.identifierValue("TabGroup", in: identifier), "Continuar")
        XCTAssertEqual(TitleFormatter.identifierValue("Icon", in: identifier), "building.2.fill")
        XCTAssertNil(TitleFormatter.identifierValue("Missing", in: identifier))
        XCTAssertNil(TitleFormatter.identifierValue("TabGroup", in: "TabGroupPickerButton"))
    }

    func testeIdentifierValueDecodesPercentEncoding() {
        XCTAssertEqual(TitleFormatter.identifierValue("TabGroup", in: "Picker?TabGroup=Meu%20Grupo"), "Meu Grupo")
    }
}
