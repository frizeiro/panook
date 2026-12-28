//
//  AppRecencyTracker.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// Keeps apps (by process id) ordered from most to least recently activated.
public struct AppRecencyTracker: Sendable {

    // MARK: - Public Variables

    /// Process ids, most recently activated first.
    public private(set) var order: [Int32] = []

    // MARK: - Life Cycle

    public init(order: [Int32] = []) {
        self.order = order
    }

    // MARK: - Public Methods

    /// Moves the app to the front.
    public mutating func didActivate(_ pid: Int32) {
        order.removeAll { $0 == pid }
        order.insert(pid, at: 0)
    }

    /// Forgets an app that quit.
    public mutating func didTerminate(_ pid: Int32) {
        order.removeAll { $0 == pid }
    }

    /// Position of the app in the recency order, or `nil` if it was never seen active.
    public func rank(of pid: Int32) -> Int? {
        order.firstIndex(of: pid)
    }
}
