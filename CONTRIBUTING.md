# Contributing to Panook

Thanks for wanting to help. Panook stays small on purpose: it asks for broad Accessibility access, so every line should be easy to read and justify.

## Before you start

- **Bugs**: open an issue with your macOS version, what you did, what you expected and what happened. If it is about a specific app (browser, terminal, Electron app), name it.
- **Features**: open an issue first, so we can agree it fits before you write code.

## Ground rules

- Public macOS APIs only. The one exception is the optional all-Spaces lookup in `PrivateWindowFinder.swift`, which is loaded at run time and falls back to the public API. Any other private symbol needs a discussion first, and the same kind of fallback.
- No new permissions (Screen Recording, Input Monitoring, network, files) without a discussion first.
- Logic that does not need AppKit goes in `Sources/PanookCore`, with unit tests in `Tests/PanookCoreTests`.
- Keep dependencies at zero.

## Workflow

```sh
swift test                 # must pass
scripts/build-app.sh       # set TEAM_ID to your own team first
open build/Panook.app
```

Describe in the pull request what you changed and how you tested it on a real Mac (Accessibility behavior cannot be unit tested).

## Translations

Every text the app shows lives in `Resources/Localizable.xcstrings`, a String Catalog that `scripts/build-app.sh` compiles into the app. Open it in Xcode or edit the JSON directly.

- New text in code: `String(localized: "Text")`, then add the key to the catalog with a translation for every language. `swift test` fails if one is missing or a translation drops a `%@` or `%lld`.
- A new language: add its translations to every key, then add its code to `CFBundleLocalizations` in `Resources/Info.plist` and to `LocalizationCatalogTests`.
- Follow the terms macOS itself uses in that language (for example, the name of the Accessibility setting).

## Code style

- Swift 6, strict concurrency.
- `///` documentation on types and non-obvious members.
- Group members with `// MARK: -` sections when a type has more than a few.
- Test methods start with `teste` (XCTest still runs them).
- Test data is fictional (`jane@example.com`, made-up window titles): never real accounts, domains or window titles.

Using an AI coding agent? It should follow [AGENTS.md](AGENTS.md), the single instruction file for agents (`CLAUDE.md` and `GEMINI.md` point to it).
