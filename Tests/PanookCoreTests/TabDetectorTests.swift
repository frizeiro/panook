//
//  TabDetectorTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class TabDetectorTests: XCTestCase {

    // MARK: - Private Variables

    private let fullScreen = StackingMatcher.Frame(
        x: 0,
        y: 69,
        width: 1512,
        height: 913
    )

    private let smaller = StackingMatcher.Frame(
        x: 100,
        y: 100,
        width: 800,
        height: 600
    )

    // MARK: - Public Methods

    func testeWindowHiddenInSameSpaceWithSameFrameIsTab() {
        let tab = candidate(index: 1, frame: fullScreen, epoch: 3)

        let hidden = TabDetector.hiddenTabs(
            candidates: [tab],
            listedFrames: [fullScreen],
            currentEpoch: 3
        )

        XCTAssertEqual(hidden, [tab.id])
    }

    func testeWindowListedOnAnotherSpaceIsKept() {
        let otherSpace = candidate(index: 1, frame: fullScreen, epoch: 2)

        let hidden = TabDetector.hiddenTabs(
            candidates: [otherSpace],
            listedFrames: [fullScreen],
            currentEpoch: 3
        )

        XCTAssertTrue(hidden.isEmpty)
    }

    func testeWindowNeverListedIsKept() {
        let neverListed = candidate(index: 1, frame: fullScreen, epoch: nil)

        let hidden = TabDetector.hiddenTabs(
            candidates: [neverListed],
            listedFrames: [fullScreen],
            currentEpoch: 3
        )

        XCTAssertTrue(hidden.isEmpty)
    }

    func testeWindowWithDifferentFrameIsKept() {
        let moved = candidate(index: 1, frame: smaller, epoch: 3)

        let hidden = TabDetector.hiddenTabs(
            candidates: [moved],
            listedFrames: [fullScreen],
            currentEpoch: 3
        )

        XCTAssertTrue(hidden.isEmpty)
    }

    func testeMinimizedWindowIsKept() {
        let minimized = candidate(index: 1, frame: fullScreen, epoch: 3, isMinimized: true)

        let hidden = TabDetector.hiddenTabs(
            candidates: [minimized],
            listedFrames: [fullScreen],
            currentEpoch: 3
        )

        XCTAssertTrue(hidden.isEmpty)
    }

    func testeWindowWithoutFrameIsKept() {
        let unknownFrame = candidate(index: 1, frame: nil, epoch: 3)

        let hidden = TabDetector.hiddenTabs(
            candidates: [unknownFrame],
            listedFrames: [fullScreen],
            currentEpoch: 3
        )

        XCTAssertTrue(hidden.isEmpty)
    }

    // MARK: - Private Methods

    private func candidate(
        index: Int,
        frame: StackingMatcher.Frame?,
        epoch: Int?,
        isMinimized: Bool = false
    ) -> TabDetector.Candidate {
        TabDetector.Candidate(
            id: WindowItem.ID(
                pid: 1,
                index: index
            ),
            frame: frame,
            lastListedEpoch: epoch,
            isMinimized: isMinimized
        )
    }
}
