//
//  SelectionCursorTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class SelectionCursorTests: XCTestCase {

    // MARK: - Public Methods

    func testeStartsOnSecondRow() {
        XCTAssertEqual(SelectionCursor(count: 3).index, 1)
    }

    func testeStartsOnOnlyRow() {
        XCTAssertEqual(SelectionCursor(count: 1).index, 0)
    }

    func testeEmptyListHasNoSelection() {
        var cursor = SelectionCursor(count: 0)
        cursor.next()
        cursor.previous()

        XCTAssertNil(cursor.index)
    }

    func testeNextWrapsAround() {
        var cursor = SelectionCursor(count: 3)
        cursor.next()
        cursor.next()

        XCTAssertEqual(cursor.index, 0)
    }

    func testePreviousWrapsAround() {
        var cursor = SelectionCursor(count: 3)
        cursor.previous()
        cursor.previous()

        XCTAssertEqual(cursor.index, 2)
    }

    func testeSelectIgnoresOutOfRange() {
        var cursor = SelectionCursor(count: 3)
        cursor.select(2)
        cursor.select(7)
        cursor.select(-1)

        XCTAssertEqual(cursor.index, 2)
    }
}
