//
//  WindowRecencyTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class WindowRecencyTests: XCTestCase {

    // MARK: - Private Variables

    private let terminalA = WindowItem.ID(pid: 1, index: 0)
    private let terminalB = WindowItem.ID(pid: 1, index: 1)
    private let safari = WindowItem.ID(pid: 2, index: 2)

    // MARK: - Public Methods

    func testeDidFocusMovesWindowToFront() {
        var recency = WindowRecency()
        recency.didFocus(terminalA)
        recency.didFocus(safari)
        recency.didFocus(terminalA)

        XCTAssertEqual(recency.order, [terminalA, safari])
    }

    func testeRetainForgetsClosedWindows() {
        var recency = WindowRecency(order: [terminalA, terminalB, safari])
        recency.retain(only: [terminalA, safari])

        XCTAssertEqual(recency.order, [terminalA, safari])
        XCTAssertNil(recency.rank(of: terminalB))
    }
}
