//
//  StackingMatcherTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class StackingMatcherTests: XCTestCase {

    // MARK: - Public Methods

    func testeMatchesByProcessAndFrame() {
        let safariA = id(pid: 1, index: 0)
        let safariB = id(pid: 1, index: 1)
        let screen = [
            screenWindow(pid: 1, x: 200),
            screenWindow(pid: 2, x: 0),
            screenWindow(pid: 1, x: 0)
        ]

        let order = StackingMatcher.stackingOrder(
            windows: [(id: safariA, frame: frame(x: 0)), (id: safariB, frame: frame(x: 200))],
            screenWindows: screen
        )

        XCTAssertEqual(order[safariB], 0)
        XCTAssertEqual(order[safariA], 2)
    }

    func testeToleratesOnePointOfRounding() {
        let window = id(pid: 1, index: 0)

        let order = StackingMatcher.stackingOrder(
            windows: [(id: window, frame: frame(x: 10.6))],
            screenWindows: [screenWindow(pid: 1, x: 10)]
        )

        XCTAssertEqual(order[window], 0)
    }

    func testeSameFrameWindowsUseDistinctPositions() {
        let first = id(pid: 1, index: 0)
        let second = id(pid: 1, index: 1)

        let order = StackingMatcher.stackingOrder(
            windows: [(id: first, frame: frame(x: 0)), (id: second, frame: frame(x: 0))],
            screenWindows: [screenWindow(pid: 1, x: 0), screenWindow(pid: 1, x: 0)]
        )

        XCTAssertEqual(order[first], 0)
        XCTAssertEqual(order[second], 1)
    }

    func testeLeavesOutWindowsWithoutMatch() {
        let otherProcess = id(pid: 1, index: 0)
        let otherFrame = id(pid: 2, index: 0)

        let order = StackingMatcher.stackingOrder(
            windows: [(id: otherProcess, frame: frame(x: 0)), (id: otherFrame, frame: frame(x: 500))],
            screenWindows: [screenWindow(pid: 3, x: 0), screenWindow(pid: 2, x: 0)]
        )

        XCTAssertTrue(order.isEmpty)
    }

    // MARK: - Private Methods

    private func id(pid: Int32, index: Int) -> WindowItem.ID {
        WindowItem.ID(
            pid: pid,
            index: index
        )
    }

    private func frame(x: Double) -> StackingMatcher.Frame {
        StackingMatcher.Frame(
            x: x,
            y: 0,
            width: 800,
            height: 600
        )
    }

    private func screenWindow(pid: Int32, x: Double) -> StackingMatcher.ScreenWindow {
        StackingMatcher.ScreenWindow(
            pid: pid,
            frame: frame(x: x)
        )
    }
}
