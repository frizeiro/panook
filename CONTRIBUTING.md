# Contributing to Panook

Thanks for wanting to help. Panook stays small on purpose: it asks for broad Accessibility access, so every line should be easy to read and justify.

## Before you start

- **Bugs**: open an issue with your macOS version, what you did, what you expected and what happened. If it is about a specific app (browser, terminal, Electron app), name it.
- **Features**: open an issue first, so we can agree it fits before you write code.

## Ground rules

- Public macOS APIs only. No private frameworks or symbols.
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

## Code style

- Swift 6, strict concurrency.
- `///` documentation on types and non-obvious members.
- Group members with `// MARK: -` sections when a type has more than a few.
