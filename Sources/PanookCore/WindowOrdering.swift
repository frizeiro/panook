//
//  WindowOrdering.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// Builds the switcher list order from the windows Panook knows about.
///
/// - Visible windows come first, minimized ones last.
/// - Windows seen focused come first, most recent first, so the second row is the window used before the current one, even on another Space.
/// - Then windows whose on-screen stacking position is known, front to back.
/// - Then the rest, grouped by app from the most recently activated app; apps never seen active go last. Ties keep the order they were read in.
public enum WindowOrdering {

    // MARK: - Public Methods

    public static func ordered(
        _ windows: [WindowItem],
        recency: AppRecencyTracker,
        windowRecency: WindowRecency = WindowRecency(),
        stackingOrder: [WindowItem.ID: Int] = [:]
    ) -> [WindowItem] {
        let indexed = windows.enumerated().map { (offset: $0.offset, window: $0.element) }

        let sorted = indexed.sorted { lhs, rhs in
            if lhs.window.isMinimized != rhs.window.isMinimized {
                return !lhs.window.isMinimized
            }
            if let result = compare(windowRecency.rank(of: lhs.window.id), windowRecency.rank(of: rhs.window.id)) {
                return result
            }
            let lhsStack = lhs.window.isMinimized ? nil : stackingOrder[lhs.window.id]
            let rhsStack = rhs.window.isMinimized ? nil : stackingOrder[rhs.window.id]
            if let result = compare(lhsStack, rhsStack) {
                return result
            }
            if let result = compare(recency.rank(of: lhs.window.pid), recency.rank(of: rhs.window.pid)) {
                return result
            }
            return lhs.offset < rhs.offset
        }

        return sorted.map(\.window)
    }

    /// Whether an accessibility window should be listed. Only standard windows count: sheets, panels, popovers and tooltips are left out.
    public static func isSwitchable(subrole: String?) -> Bool {
        subrole == "AXStandardWindow"
    }

    // MARK: - Private Methods

    /// Known ranks come before unknown ones and lower before higher; `nil` when both are equal or unknown.
    private static func compare(_ lhs: Int?, _ rhs: Int?) -> Bool? {
        switch (lhs, rhs) {
        case let (lhs?, rhs?):
            return lhs == rhs ? nil : lhs < rhs
        case (.some, .none):
            return true
        case (.none, .some):
            return false
        case (.none, .none):
            return nil
        }
    }
}
