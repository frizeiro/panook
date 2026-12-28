//
//  StackingMatcher.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// Matches accessibility windows to the on-screen stacking order by owner process and frame, using public APIs only.
public enum StackingMatcher {

    // MARK: - Public Variables

    /// Position and size of a window in global screen coordinates (top-left origin), as both the Accessibility API and the window list report them.
    public struct Frame: Equatable, Sendable {
        public let x: Double
        public let y: Double
        public let width: Double
        public let height: Double

        public init(
            x: Double,
            y: Double,
            width: Double,
            height: Double
        ) {
            self.x = x
            self.y = y
            self.width = width
            self.height = height
        }

        /// Equal within one point, to absorb rounding between the two sources.
        public func matches(_ other: Frame) -> Bool {
            abs(x - other.x) <= 1 && abs(y - other.y) <= 1 && abs(width - other.width) <= 1 && abs(height - other.height) <= 1
        }
    }

    /// One on-screen window from the window list, front to back.
    public struct ScreenWindow: Equatable, Sendable {
        public let pid: Int32
        public let frame: Frame

        public init(
            pid: Int32,
            frame: Frame
        ) {
            self.pid = pid
            self.frame = frame
        }
    }

    // MARK: - Public Methods

    /// Gives each accessibility window the position (0 = frontmost) of the first unused on-screen window with the same process and frame. Windows without a match are left out.
    public static func stackingOrder(
        windows: [(id: WindowItem.ID, frame: Frame)],
        screenWindows: [ScreenWindow]
    ) -> [WindowItem.ID: Int] {
        var used = Set<Int>()
        var order: [WindowItem.ID: Int] = [:]

        for window in windows {
            let match = screenWindows.indices.first { position in
                !used.contains(position)
                    && screenWindows[position].pid == window.id.pid
                    && screenWindows[position].frame.matches(window.frame)
            }
            if let match {
                used.insert(match)
                order[window.id] = match
            }
        }
        return order
    }
}
