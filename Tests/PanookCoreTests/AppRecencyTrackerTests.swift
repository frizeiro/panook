//
//  AppRecencyTrackerTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class AppRecencyTrackerTests: XCTestCase {

    // MARK: - Public Methods

    func testeDidActivateMovesAppToFront() {
        var tracker = AppRecencyTracker()
        tracker.didActivate(10)
        tracker.didActivate(20)
        tracker.didActivate(10)

        XCTAssertEqual(tracker.order, [10, 20])
    }

    func testeDidTerminateForgetsApp() {
        var tracker = AppRecencyTracker(order: [10, 20, 30])
        tracker.didTerminate(20)

        XCTAssertEqual(tracker.order, [10, 30])
        XCTAssertNil(tracker.rank(of: 20))
    }

    func testeRankFollowsOrder() {
        let tracker = AppRecencyTracker(order: [30, 10])

        XCTAssertEqual(tracker.rank(of: 30), 0)
        XCTAssertEqual(tracker.rank(of: 10), 1)
        XCTAssertNil(tracker.rank(of: 99))
    }
}
