//
//  WindowOrdering.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// Builds the switcher list order from the windows read from each app.
///
/// - Visible windows come first, grouped by app from the most recently activated app; apps never seen active go last, in the order they were read.
/// - Inside an app, windows keep the order the app reported (front to back).
/// - Minimized windows go after all visible ones, following the same app order.
public enum WindowOrdering {

    // MARK: - Public Methods

    public static func ordered(
        _ windows: [WindowItem],
        recency: AppRecencyTracker
    ) -> [WindowItem] {
        let unknownRank = Int.max
        let indexed = windows.enumerated().map { (offset: $0.offset, window: $0.element) }

        let sorted = indexed.sorted { lhs, rhs in
            if lhs.window.isMinimized != rhs.window.isMinimized {
                return !lhs.window.isMinimized
            }
            let lhsRank = recency.rank(of: lhs.window.pid) ?? unknownRank
            let rhsRank = recency.rank(of: rhs.window.pid) ?? unknownRank
            if lhsRank != rhsRank {
                return lhsRank < rhsRank
            }
            return lhs.offset < rhs.offset
        }

        return sorted.map(\.window)
    }

    /// Whether an accessibility window should be listed. Only standard windows count: sheets, panels, popovers and tooltips are left out.
    public static func isSwitchable(subrole: String?) -> Bool {
        subrole == "AXStandardWindow"
    }
}
