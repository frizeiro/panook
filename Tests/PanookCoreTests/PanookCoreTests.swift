//
//  PanookCoreTests.swift
//  PanookCoreTests
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import XCTest
@testable import PanookCore

final class PanookCoreTests: XCTestCase {

    // MARK: - Public Methods

    func testeVersionIsSemantic() {
        XCTAssertEqual(PanookCore.version.split(separator: ".").count, 3)
    }
}
