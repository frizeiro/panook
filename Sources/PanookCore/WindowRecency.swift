//
//  WindowRecency.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// Keeps windows ordered from most to least recently focused, across Spaces.
public struct WindowRecency: Sendable {

    // MARK: - Public Variables

    /// Window ids, most recently focused first.
    public private(set) var order: [WindowItem.ID] = []

    // MARK: - Life Cycle

    public init(order: [WindowItem.ID] = []) {
        self.order = order
    }

    // MARK: - Public Methods

    /// Moves the window to the front.
    public mutating func didFocus(_ id: WindowItem.ID) {
        order.removeAll { $0 == id }
        order.insert(id, at: 0)
    }

    /// Forgets windows that no longer exist.
    public mutating func retain(only ids: Set<WindowItem.ID>) {
        order.removeAll { !ids.contains($0) }
    }

    /// Position of the window in the focus order, or `nil` if it was never seen focused.
    public func rank(of id: WindowItem.ID) -> Int? {
        order.firstIndex(of: id)
    }
}
