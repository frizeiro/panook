//
//  SafariWindowReader.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import ApplicationServices
import PanookCore

/// Reads what tells Safari windows apart from the window's own toolbar: tab group, profile icon and the address of the current tab.
///
/// Safari does not expose the profile name; the profile icon comes from the tab group picker button, whose identifier looks like `TabGroupPickerButton?TabGroup=Work&Icon=building.2.fill`.
enum SafariWindowReader {

    // MARK: - Internal Variables

    static let bundleIdentifier = "com.apple.Safari"

    struct Details {
        var tabGroup: String?
        var profileSymbol: String?
        var address: String?
    }

    // MARK: - Static Private Variables

    private static let pickerPrefix = "TabGroupPickerButton"
    private static let addressFieldIdentifier = "WEB_BROWSER_ADDRESS_AND_SEARCH_FIELD"
    private static let maxDepth = 5

    /// Subtrees that never hold the toolbar items and would only cost Accessibility calls.
    private static let skippedIdentifierPrefixes = ["BrowserView", "TabBar", "FavoritesBarView"]

    // MARK: - Internal Methods

    static func details(of window: AXUIElement) -> Details {
        var details = Details()
        visit(window, depth: 0, into: &details)
        return details
    }

    // MARK: - Private Methods

    private static func visit(
        _ element: AXUIElement,
        depth: Int,
        into details: inout Details
    ) {
        guard depth <= maxDepth, details.tabGroup == nil || details.address == nil else { return }

        if let identifier: String = attribute(element, kAXIdentifierAttribute) {
            if skippedIdentifierPrefixes.contains(where: identifier.hasPrefix) {
                return
            }
            if identifier.hasPrefix(pickerPrefix) {
                details.tabGroup = TitleFormatter.identifierValue("TabGroup", in: identifier)
                details.profileSymbol = TitleFormatter.identifierValue("Icon", in: identifier)
            } else if identifier == addressFieldIdentifier {
                details.address = attribute(element, kAXValueAttribute)
                return
            }
        }

        let children: [AXUIElement] = attribute(element, kAXChildrenAttribute) ?? []
        for child in children {
            visit(child, depth: depth + 1, into: &details)
        }
    }

    private static func attribute<T>(_ element: AXUIElement, _ name: String) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value as? T
    }
}
