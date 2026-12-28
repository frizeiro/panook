//
//  WindowAliasesTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class WindowAliasesTests: XCTestCase {

    // MARK: - Private Variables

    private let terminal = WindowItem.ID(pid: 1, index: 0)
    private let safari = WindowItem.ID(pid: 2, index: 1)

    // MARK: - Public Methods

    func testeSetNameTrimsSpaces() {
        var aliases = WindowAliases()
        aliases.setName("  Laudos  ", for: terminal)

        XCTAssertEqual(aliases.name(for: terminal), "Laudos")
    }

    func testeBlankNameRemovesAlias() {
        var aliases = WindowAliases()
        aliases.setName("Laudos", for: terminal)
        aliases.setName("   ", for: terminal)

        XCTAssertNil(aliases.name(for: terminal))
    }

    func testeRetainForgetsClosedWindows() {
        var aliases = WindowAliases()
        aliases.setName("Laudos", for: terminal)
        aliases.setName("Trabalho", for: safari)
        aliases.retain(only: [safari])

        XCTAssertNil(aliases.name(for: terminal))
        XCTAssertEqual(aliases.name(for: safari), "Trabalho")
    }

    func testeDisplayTitlePrefersCustomName() {
        let item = WindowItem(
            id: terminal,
            appName: "Terminal",
            title: "frizeiro@mac",
            isMinimized: false,
            customName: "Laudos"
        )

        XCTAssertEqual(item.displayTitle, "Laudos")
    }

    func testeDisplayTitleIgnoresEmptyCustomName() {
        let item = WindowItem(
            id: terminal,
            appName: "Terminal",
            title: "frizeiro@mac",
            isMinimized: false,
            customName: ""
        )

        XCTAssertEqual(item.displayTitle, "frizeiro@mac")
    }
}
