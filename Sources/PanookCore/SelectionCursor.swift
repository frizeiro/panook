//
//  SelectionCursor.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// The highlighted row of the switcher, moving in a circle.
public struct SelectionCursor: Equatable, Sendable {

    // MARK: - Public Variables

    public let count: Int

    /// Highlighted row, or `nil` when the list is empty.
    public private(set) var index: Int?

    // MARK: - Life Cycle

    /// Starts on the second row, like Cmd+Tab: one press goes back to the previous window. With a single row it starts on it.
    public init(count: Int) {
        self.count = max(count, 0)
        switch self.count {
        case 0: index = nil
        case 1: index = 0
        default: index = 1
        }
    }

    // MARK: - Public Methods

    public mutating func next() {
        guard let index else { return }
        self.index = (index + 1) % count
    }

    public mutating func previous() {
        guard let index else { return }
        self.index = (index - 1 + count) % count
    }

    /// Moves to a row; out-of-range values are ignored.
    public mutating func select(_ row: Int) {
        guard (0..<count).contains(row) else { return }
        index = row
    }
}
