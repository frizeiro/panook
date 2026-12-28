//
//  AllSpacesLookup.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// Decisions around the private lookup that finds windows on every Space: which windows are background tabs, and when the lookup looks broken and Panook should fall back to remembering windows Space by Space.
public enum AllSpacesLookup {

    // MARK: - Public Variables

    /// A window with the number of Spaces the window server says it is on.
    public struct SpaceInfo: Sendable {
        public let id: WindowItem.ID
        /// Number of Spaces the window is on; `nil` when the window server could not be asked.
        public let spaceCount: Int?
        public let isMinimized: Bool
        public let isAppHidden: Bool

        public init(
            id: WindowItem.ID,
            spaceCount: Int?,
            isMinimized: Bool,
            isAppHidden: Bool
        ) {
            self.id = id
            self.spaceCount = spaceCount
            self.isMinimized = isMinimized
            self.isAppHidden = isAppHidden
        }
    }

    // MARK: - Public Methods

    /// Ids of the windows that are background tabs: on no Space, while not minimized and with their app not hidden (those may have no Space either).
    ///
    /// When no window at all is on a Space, the answer cannot be trusted and nothing is reported.
    public static func backgroundTabs(_ windows: [SpaceInfo]) -> Set<WindowItem.ID> {
        let known = windows.filter { $0.spaceCount != nil }
        guard known.contains(where: { ($0.spaceCount ?? 0) > 0 }) else { return [] }
        return Set(
            known
                .filter { $0.spaceCount == 0 && !$0.isMinimized && !$0.isAppHidden }
                .map(\.id)
        )
    }

    /// Whether the lookup looks broken: it should find at least the windows the public API lists on the current Space, so it fails when it finds none for most of the apps that have some.
    ///
    /// - Parameters:
    ///   - listed: windows the public API listed on the current Space, per app.
    ///   - found: windows the lookup found, per app.
    public static func looksBroken(
        listed: [Int32: Int],
        found: [Int32: Int]
    ) -> Bool {
        let checked = listed.filter { $0.value > 0 }.map(\.key)
        guard !checked.isEmpty else { return false }
        let failures = checked.filter { (found[$0] ?? 0) == 0 }.count
        return failures * 2 > checked.count
    }
}
