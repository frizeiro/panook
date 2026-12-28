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

    func testeSafariTitleDropsTabGroupPrefix() {
        XCTAssertEqual(
            TitleFormatter.safariTitle(
                "Continuar — Pull requests",
                tabGroup: "Continuar"
            ),
            "Pull requests"
        )
    }

    func testeSafariTitleKeepsDashWhenItIsNotTheTabGroup() {
        XCTAssertEqual(
            TitleFormatter.safariTitle(
                "Release — Notes",
                tabGroup: "Continuar"
            ),
            "Release — Notes"
        )
    }

    func testeSafariTitleWithoutTabGroupStaysTheSame() {
        XCTAssertEqual(
            TitleFormatter.safariTitle(
                "Continuar — Pull requests",
                tabGroup: nil
            ),
            "Continuar — Pull requests"
        )
    }

    func testeSafariTitleThatIsOnlyThePrefixStaysTheSame() {
        XCTAssertEqual(
            TitleFormatter.safariTitle(
                "Continuar — ",
                tabGroup: "Continuar"
            ),
            "Continuar — "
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
