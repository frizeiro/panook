//
//  WindowAliases.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import Foundation

/// Names the user gave to windows. A name lives as long as its window: windows have no identity that survives being closed or Panook restarting.
public struct WindowAliases: Sendable {

    // MARK: - Private Variables

    private var names: [WindowItem.ID: String] = [:]

    // MARK: - Life Cycle

    public init() {}

    // MARK: - Public Methods

    /// Sets the name of a window; a blank name removes it.
    public mutating func setName(
        _ name: String,
        for id: WindowItem.ID
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        names[id] = trimmed.isEmpty ? nil : trimmed
    }

    public func name(for id: WindowItem.ID) -> String? {
        names[id]
    }

    /// Forgets names of windows that no longer exist.
    public mutating func retain(only ids: Set<WindowItem.ID>) {
        names = names.filter { ids.contains($0.key) }
    }
}
