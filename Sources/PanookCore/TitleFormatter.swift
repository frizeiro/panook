//
//  TitleFormatter.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import Foundation

/// Cleans window titles for the switcher list, per app.
public enum TitleFormatter {

    // MARK: - Public Methods

    /// Terminal appends the window size (`— 135×35`), which only takes room in the list.
    public static func terminalTitle(_ title: String) -> String {
        guard let range = title.range(of: #"\s+—\s+\d+×\d+$"#, options: .regularExpression) else { return title }
        return String(title[..<range.lowerBound])
    }

    /// Gmail titles carry the folder, unread count and account (`Inbox (3) - me@example.com - Gmail`); the list only needs the account: `Gmail - me@example.com`.
    ///
    /// Applies when the app is a Gmail web app (its name contains "Gmail") or the title ends with "Gmail" (a browser tab). Returns `nil` otherwise, or when the title has no email address.
    public static func gmailTitle(
        _ title: String,
        appName: String
    ) -> String? {
        let isGmailApp = appName.localizedCaseInsensitiveContains("gmail")
        let isGmailTab = title.trimmingCharacters(in: .whitespaces).lowercased().hasSuffix("gmail")
        guard isGmailApp || isGmailTab,
              let range = title.range(of: #"[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}"#, options: .regularExpression) else { return nil }
        return "Gmail - \(title[range])"
    }

    /// Host of an address shown in a browser, without `www.`; `nil` when it is not a web address.
    public static func domain(of address: String?) -> String? {
        guard let address,
              let components = URLComponents(string: address),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = components.host, !host.isEmpty else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// Reads one value from an Accessibility identifier shaped like a query string, such as `TabGroupPickerButton?TabGroup=Work&Icon=building.2.fill`.
    public static func identifierValue(
        _ key: String,
        in identifier: String
    ) -> String? {
        guard let query = identifier.split(separator: "?", maxSplits: 1).dropFirst().first else { return nil }
        for pair in query.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1)
            if parts.count == 2, parts[0] == key {
                let value = String(parts[1])
                return value.removingPercentEncoding ?? value
            }
        }
        return nil
    }
}
