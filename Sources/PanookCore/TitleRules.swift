//
//  TitleRules.swift
//  PanookCore
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import Foundation

/// Find-and-replace rules for window titles, read from the user's rules file.
///
/// Rules run in order, each on the result of the previous one, like a list of `sed` substitutions. A rule with an invalid regular expression is skipped and reported in `invalidRules`.
public struct TitleRules {

    // MARK: - Public Variables

    /// One substitution, as written in the rules file.
    public struct Rule: Codable, Equatable, Sendable {

        /// Which app the rule applies to: a bundle identifier (exact) or part of the app's name (case ignored). `nil` applies to every app.
        public var app: String?

        /// Regular expression searched in the title (`NSRegularExpression` syntax).
        public var match: String

        /// Replacement for every match; `$1`, `$2`… insert the captured groups, and an empty text removes the match.
        public var replace: String

        public init(
            app: String? = nil,
            match: String,
            replace: String
        ) {
            self.app = app
            self.match = match
            self.replace = replace
        }
    }

    /// Rules skipped because their regular expression does not compile.
    public let invalidRules: [Rule]

    /// Number of rules in use.
    public var count: Int {
        compiled.count
    }

    /// The rules Panook ships with: Terminal without the window size, Gmail reduced to its account.
    public static let defaults: [Rule] = [
        Rule(
            app: "com.apple.Terminal",
            match: #"\s+—\s+\d+×\d+$"#,
            replace: ""
        ),
        Rule(
            app: "Gmail",
            match: #"^.*?([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}).*$"#,
            replace: "Gmail - $1"
        ),
        Rule(
            match: #"(?i)^.*?([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}).*-\s*Gmail\s*$"#,
            replace: "Gmail - $1"
        )
    ]

    // MARK: - Private Variables

    /// Shape of the rules file: an object, so other settings can join later.
    private struct File: Codable {
        var rules: [Rule]
    }

    private let compiled: [(rule: Rule, expression: NSRegularExpression)]

    // MARK: - Life Cycle

    public init(rules: [Rule]) {
        var compiled: [(rule: Rule, expression: NSRegularExpression)] = []
        var invalid: [Rule] = []
        for rule in rules {
            if let expression = try? NSRegularExpression(pattern: rule.match) {
                compiled.append((rule: rule, expression: expression))
            } else {
                invalid.append(rule)
            }
        }
        self.compiled = compiled
        self.invalidRules = invalid
    }

    /// Reads a rules file. Throws when the file is not valid JSON of the expected shape.
    public init(data: Data) throws {
        self.init(rules: try JSONDecoder().decode(File.self, from: data).rules)
    }

    // MARK: - Public Methods

    /// Applies every rule of the app to the title, in order.
    public func apply(
        to title: String,
        appName: String,
        bundleIdentifier: String?
    ) -> String {
        var result = title
        for (rule, expression) in compiled where Self.rule(rule, appliesToAppNamed: appName, bundleIdentifier: bundleIdentifier) {
            result = expression.stringByReplacingMatches(
                in: result,
                range: NSRange(result.startIndex..., in: result),
                withTemplate: rule.replace
            )
        }
        return result
    }

    /// Contents of a rules file with the given rules, formatted for people to edit.
    public static func fileData(for rules: [Rule]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(File(rules: rules))
    }

    // MARK: - Private Methods

    private static func rule(
        _ rule: Rule,
        appliesToAppNamed appName: String,
        bundleIdentifier: String?
    ) -> Bool {
        guard let app = rule.app, !app.isEmpty else { return true }
        return app == bundleIdentifier || appName.localizedCaseInsensitiveContains(app)
    }
}
