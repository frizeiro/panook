//
//  WindowOrderingTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class WindowOrderingTests: XCTestCase {

    // MARK: - Public Methods

    func testeGroupsWindowsByMostRecentApp() {
        let windows = [
            window(pid: 1, index: 0, title: "Safari A"),
            window(pid: 2, index: 0, title: "Terminal A"),
            window(pid: 1, index: 1, title: "Safari B"),
            window(pid: 2, index: 1, title: "Terminal B")
        ]
        let recency = AppRecencyTracker(order: [2, 1])

        let titles = WindowOrdering.ordered(windows, recency: recency).map(\.title)

        XCTAssertEqual(titles, ["Terminal A", "Terminal B", "Safari A", "Safari B"])
    }

    func testeKeepsReadOrderForAppsNeverActivated() {
        let windows = [
            window(pid: 5, index: 0, title: "Unknown 1"),
            window(pid: 1, index: 0, title: "Known"),
            window(pid: 6, index: 0, title: "Unknown 2")
        ]
        let recency = AppRecencyTracker(order: [1])

        let titles = WindowOrdering.ordered(windows, recency: recency).map(\.title)

        XCTAssertEqual(titles, ["Known", "Unknown 1", "Unknown 2"])
    }

    func testePutsMinimizedWindowsLast() {
        let windows = [
            window(pid: 1, index: 0, title: "Safari minimized", isMinimized: true),
            window(pid: 1, index: 1, title: "Safari visible"),
            window(pid: 2, index: 0, title: "Terminal visible")
        ]
        let recency = AppRecencyTracker(order: [1, 2])

        let titles = WindowOrdering.ordered(windows, recency: recency).map(\.title)

        XCTAssertEqual(titles, ["Safari visible", "Terminal visible", "Safari minimized"])
    }

    func testeStackingOrderPutsPreviousWindowOfSameAppSecond() {
        let safariFront = window(pid: 1, index: 0, title: "Safari front")
        let safariBehind = window(pid: 1, index: 1, title: "Safari behind")
        let terminal = window(pid: 2, index: 0, title: "Terminal")
        let stacking = [
            safariFront.id: 0,
            safariBehind.id: 1,
            terminal.id: 2
        ]
        let recency = AppRecencyTracker(order: [1, 2])

        let titles = WindowOrdering.ordered(
            [terminal, safariBehind, safariFront],
            recency: recency,
            stackingOrder: stacking
        ).map(\.title)

        XCTAssertEqual(titles, ["Safari front", "Safari behind", "Terminal"])
    }

    func testeStackingOrderPutsOtherAppSecondWhenItIsBehind() {
        let safariFront = window(pid: 1, index: 0, title: "Safari front")
        let safariBack = window(pid: 1, index: 1, title: "Safari back")
        let terminal = window(pid: 2, index: 0, title: "Terminal")
        let stacking = [
            safariFront.id: 0,
            terminal.id: 1,
            safariBack.id: 2
        ]
        let recency = AppRecencyTracker(order: [1, 2])

        let titles = WindowOrdering.ordered(
            [safariFront, safariBack, terminal],
            recency: recency,
            stackingOrder: stacking
        ).map(\.title)

        XCTAssertEqual(titles, ["Safari front", "Terminal", "Safari back"])
    }

    func testeWindowRecencyWinsAcrossSpaces() {
        let terminalFullScreen = window(pid: 1, index: 0, title: "Terminal full screen")
        let safariOtherSpace = window(pid: 2, index: 0, title: "Safari other Space")
        let terminalOtherSpace = window(pid: 1, index: 1, title: "Terminal other Space")
        let windowRecency = WindowRecency(order: [terminalFullScreen.id, terminalOtherSpace.id, safariOtherSpace.id])

        let titles = WindowOrdering.ordered(
            [safariOtherSpace, terminalOtherSpace, terminalFullScreen],
            recency: AppRecencyTracker(order: [2, 1]),
            windowRecency: windowRecency,
            stackingOrder: [terminalFullScreen.id: 0]
        ).map(\.title)

        XCTAssertEqual(titles, ["Terminal full screen", "Terminal other Space", "Safari other Space"])
    }

    func testeWindowsNeverFocusedFollowFocusedOnes() {
        let focused = window(pid: 2, index: 0, title: "Focused")
        let stacked = window(pid: 1, index: 0, title: "Stacked")
        let unknown = window(pid: 3, index: 0, title: "Unknown")

        let titles = WindowOrdering.ordered(
            [unknown, stacked, focused],
            recency: AppRecencyTracker(order: [1, 2, 3]),
            windowRecency: WindowRecency(order: [focused.id]),
            stackingOrder: [stacked.id: 0]
        ).map(\.title)

        XCTAssertEqual(titles, ["Focused", "Stacked", "Unknown"])
    }

    func testeMinimizedStaysLastEvenIfRecentlyFocused() {
        let minimized = window(pid: 1, index: 0, title: "Minimized", isMinimized: true)
        let visible = window(pid: 2, index: 0, title: "Visible")

        let titles = WindowOrdering.ordered(
            [minimized, visible],
            recency: AppRecencyTracker(),
            windowRecency: WindowRecency(order: [minimized.id])
        ).map(\.title)

        XCTAssertEqual(titles, ["Visible", "Minimized"])
    }

    func testeUnmatchedVisibleWindowsFollowStackedOnes() {
        let stacked = window(pid: 2, index: 0, title: "Stacked")
        let unmatched = window(pid: 1, index: 0, title: "Unmatched")
        let recency = AppRecencyTracker(order: [1, 2])

        let titles = WindowOrdering.ordered(
            [unmatched, stacked],
            recency: recency,
            stackingOrder: [stacked.id: 0]
        ).map(\.title)

        XCTAssertEqual(titles, ["Stacked", "Unmatched"])
    }

    func testeIsSwitchableOnlyForStandardWindows() {
        XCTAssertTrue(WindowOrdering.isSwitchable(subrole: "AXStandardWindow"))
        XCTAssertFalse(WindowOrdering.isSwitchable(subrole: "AXDialog"))
        XCTAssertFalse(WindowOrdering.isSwitchable(subrole: "AXFloatingWindow"))
        XCTAssertFalse(WindowOrdering.isSwitchable(subrole: nil))
    }

    func testeDisplayTitleFallsBackToAppName() {
        XCTAssertEqual(window(pid: 1, index: 0, title: "").displayTitle, "App 1")
        XCTAssertEqual(window(pid: 1, index: 0, title: "Doc").displayTitle, "Doc")
    }

    // MARK: - Private Methods

    private func window(
        pid: Int32,
        index: Int,
        title: String,
        isMinimized: Bool = false
    ) -> WindowItem {
        WindowItem(
            id: WindowItem.ID(
                pid: pid,
                index: index
            ),
            appName: "App \(pid)",
            title: title,
            isMinimized: isMinimized
        )
    }
}
