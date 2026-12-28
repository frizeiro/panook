//
//  WindowItem.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

/// A window that can be switched to, as shown in the switcher list.
public struct WindowItem: Identifiable, Equatable, Sendable {

    // MARK: - Public Variables

    /// Identity of the window within one snapshot: owning process plus the position the app reported it at.
    public struct ID: Hashable, Sendable {
        public let pid: Int32
        public let index: Int

        public init(pid: Int32, index: Int) {
            self.pid = pid
            self.index = index
        }
    }

    public let id: ID
    public let appName: String
    public let title: String
    public let isMinimized: Bool

    public var pid: Int32 { id.pid }

    /// Text shown in the list: the window title, or the app name for untitled windows.
    public var displayTitle: String {
        title.isEmpty ? appName : title
    }

    // MARK: - Life Cycle

    public init(
        id: ID,
        appName: String,
        title: String,
        isMinimized: Bool
    ) {
        self.id = id
        self.appName = appName
        self.title = title
        self.isMinimized = isMinimized
    }
}
