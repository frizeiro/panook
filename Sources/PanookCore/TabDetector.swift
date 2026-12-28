//
//  TabDetector.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// Tells which remembered windows became background tabs, so a tabbed window shows up once, as its selected tab.
///
/// In macOS native tabs every tab is its own window, and the Accessibility API only lists the selected one. A window that was listed on the current Space, is now missing without a Space change, and has the same frame as a window of the same app that is still listed, was hidden behind another tab.
public enum TabDetector {

    // MARK: - Public Variables

    /// A remembered window of the app being scanned.
    public struct Candidate: Sendable {
        public let id: WindowItem.ID
        public let frame: StackingMatcher.Frame?
        /// The Space epoch in which the window was last listed, or `nil` if never.
        public let lastListedEpoch: Int?
        public let isMinimized: Bool

        public init(
            id: WindowItem.ID,
            frame: StackingMatcher.Frame?,
            lastListedEpoch: Int?,
            isMinimized: Bool
        ) {
            self.id = id
            self.frame = frame
            self.lastListedEpoch = lastListedEpoch
            self.isMinimized = isMinimized
        }
    }

    // MARK: - Public Methods

    /// Ids of the candidates that are now background tabs.
    ///
    /// - Parameters:
    ///   - candidates: remembered windows of the app that are not listed right now.
    ///   - listedFrames: frames of the app's windows listed right now.
    ///   - currentEpoch: increases on every Space change.
    public static func hiddenTabs(
        candidates: [Candidate],
        listedFrames: [StackingMatcher.Frame],
        currentEpoch: Int
    ) -> Set<WindowItem.ID> {
        Set(
            candidates
                .filter { candidate in
                    guard !candidate.isMinimized,
                          candidate.lastListedEpoch == currentEpoch,
                          let frame = candidate.frame else { return false }
                    return listedFrames.contains { $0.matches(frame) }
                }
                .map(\.id)
        )
    }
}
