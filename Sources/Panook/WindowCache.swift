//
//  WindowCache.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import ApplicationServices
import PanookCore

/// Remembers every window seen on any Space, because the Accessibility API only lists the windows of the current Space.
///
/// Each window keeps a stable id for as long as it exists; two elements are the same window when `CFEqual` says so.
@MainActor
final class WindowCache {

    // MARK: - Internal Variables

    struct Entry {
        let id: WindowItem.ID
        let element: AXUIElement
    }

    /// Entries in the order they were first seen.
    private(set) var entries: [Entry] = []

    // MARK: - Private Variables

    private var nextSerial = 0
    private var listedEpochs: [WindowItem.ID: Int] = [:]

    // MARK: - Internal Methods

    /// Adds the windows not known yet and returns the id of each given element, in the same order.
    @discardableResult
    func merge(
        _ elements: [AXUIElement],
        pid: Int32
    ) -> [WindowItem.ID] {
        elements.map { element in
            if let known = id(of: element, pid: pid) {
                return known
            }
            let id = WindowItem.ID(
                pid: pid,
                index: nextSerial
            )
            nextSerial += 1
            entries.append(
                Entry(
                    id: id,
                    element: element
                )
            )
            return id
        }
    }

    /// Id of an element already in the cache.
    func id(
        of element: AXUIElement,
        pid: Int32
    ) -> WindowItem.ID? {
        entries.first { $0.id.pid == pid && CFEqual($0.element, element) }?.id
    }

    /// Records that the windows were listed by the Accessibility API during the given Space epoch.
    func markListed(
        _ ids: [WindowItem.ID],
        epoch: Int
    ) {
        ids.forEach { listedEpochs[$0] = epoch }
    }

    /// Space epoch in which the window was last listed, or `nil` if never.
    func lastListedEpoch(of id: WindowItem.ID) -> Int? {
        listedEpochs[id]
    }

    /// Drops windows whose app quit.
    func removeApps(notIn pids: Set<Int32>) {
        remove(Set(entries.filter { !pids.contains($0.id.pid) }.map(\.id)))
    }

    /// Drops the given windows (closed, no longer switchable or hidden behind another tab).
    func remove(_ ids: Set<WindowItem.ID>) {
        guard !ids.isEmpty else { return }
        entries.removeAll { ids.contains($0.id) }
        ids.forEach { listedEpochs[$0] = nil }
    }
}
