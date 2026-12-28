//
//  AllSpacesLookupTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class AllSpacesLookupTests: XCTestCase {

    // MARK: - Public Methods

    func testeWindowOnNoSpaceIsBackgroundTab() {
        let tabs = AllSpacesLookup.backgroundTabs([
            info(1, spaces: 1),
            info(2, spaces: 0)
        ])

        XCTAssertEqual(tabs, [id(2)])
    }

    func testeMinimizedWindowIsNotBackgroundTab() {
        let tabs = AllSpacesLookup.backgroundTabs([
            info(1, spaces: 1),
            info(2, spaces: 0, minimized: true)
        ])

        XCTAssertTrue(tabs.isEmpty)
    }

    func testeWindowOfHiddenAppIsNotBackgroundTab() {
        let tabs = AllSpacesLookup.backgroundTabs([
            info(1, spaces: 1),
            info(2, spaces: 0, appHidden: true)
        ])

        XCTAssertTrue(tabs.isEmpty)
    }

    func testeUnknownSpacesAreNotBackgroundTabs() {
        let tabs = AllSpacesLookup.backgroundTabs([
            info(1, spaces: 1),
            info(2, spaces: nil)
        ])

        XCTAssertTrue(tabs.isEmpty)
    }

    func testeNoWindowOnAnySpaceReportsNothing() {
        let tabs = AllSpacesLookup.backgroundTabs([
            info(1, spaces: 0),
            info(2, spaces: 0)
        ])

        XCTAssertTrue(tabs.isEmpty)
    }

    func testeLookupFindingListedWindowsWorks() {
        XCTAssertFalse(AllSpacesLookup.looksBroken(listed: [1: 2, 2: 1], found: [1: 3, 2: 1]))
    }

    func testeLookupFindingNothingIsBroken() {
        XCTAssertTrue(AllSpacesLookup.looksBroken(listed: [1: 2, 2: 1], found: [:]))
    }

    func testeOneSlowAppAmongManyIsNotBroken() {
        XCTAssertFalse(AllSpacesLookup.looksBroken(listed: [1: 1, 2: 1, 3: 1], found: [1: 1, 2: 1]))
    }

    func testeNothingListedIsNotBroken() {
        XCTAssertFalse(AllSpacesLookup.looksBroken(listed: [1: 0], found: [:]))
    }

    // MARK: - Private Methods

    private func id(_ index: Int) -> WindowItem.ID {
        WindowItem.ID(
            pid: 1,
            index: index
        )
    }

    private func info(
        _ index: Int,
        spaces: Int?,
        minimized: Bool = false,
        appHidden: Bool = false
    ) -> AllSpacesLookup.SpaceInfo {
        AllSpacesLookup.SpaceInfo(
            id: id(index),
            spaceCount: spaces,
            isMinimized: minimized,
            isAppHidden: appHidden
        )
    }
}
