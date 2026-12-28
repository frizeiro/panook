<p align="center">
  <img src="docs/assets/icon.png" width="128" height="128" alt="Panook icon: a fan of windows">
</p>

<h1 align="center">Panook</h1>

<p align="center">
  <strong>The cozy window switcher for macOS.</strong><br>
  Switch between windows, not apps. Tiny, open source, no screen recording.
</p>

> *Panook* = **pane** (a window) + **nook** (a cozy little corner): the corner where all your windows stay within reach.

Two Safari windows and two Terminal windows? macOS's Cmd+Tab only knows about apps. Panook lists **every window of every app**, across Spaces and full-screen apps, and jumps straight to the one you pick.

## Features

- **Window switcher on Option+Tab**, or on **Cmd+Tab** if you want it to replace the system switcher.
- **A quick tap goes back** to the window you used before, even another window of the same app.
- **Every Space and full-screen app**, found as soon as Panook starts and ordered by when you last used each window.
- **One row per window** for apps with native tabs (like Terminal), showing the open tab.
- **Clear names**: Safari rows show the profile icon and the site; Gmail shows the account; Terminal drops the size suffix.
- **Title rules**: your own find-and-replace rules (regular expressions) for window titles, in a JSON file.
- **Rename any window** for as long as it exists.
- **Lightweight**: no polling while idle, no thumbnails, no network.
- **In your language**: English, Portuguese (Brazil), Spanish, French, German, Italian, Japanese, Korean and Chinese (Simplified and Traditional). Panook follows the language order in System Settings, picks the closest one it has (Portuguese from Portugal gets Brazilian Portuguese) and falls back to English.

## Usage

| Keys | What happens |
|---|---|
| Option + Tab, quick tap | Back to the previous window |
| Hold Option, press Tab | Show the list; Tab moves down |
| Option + Shift + Tab | Move up |
| Arrow keys | Move the selection |
| Release Option, or Return | Switch to the selected window |
| Esc | Cancel |
| Click a row | Switch to that window |

**Replace ⌘Tab** (menu bar icon) makes the same keys work with Cmd in place of Option.

**Rename Windows…** (menu bar icon) gives a window a name shown instead of its title, until the window closes or Panook restarts.

### Title rules

**Edit Title Rules…** (menu bar icon) opens `~/Library/Application Support/Panook/rules.json`. Each rule replaces every match of a regular expression in the titles of one app, and the rules run in order, each on the result of the previous one:

```json
{
  "rules": [
    {
      "app": "com.apple.Terminal",
      "match": "\\s+—\\s+\\d+×\\d+$",
      "replace": ""
    }
  ]
}
```

- `app`: a bundle id (exact) or part of the app's name (case ignored). Leave it out to apply the rule to every app.
- `match`: the regular expression ([`NSRegularExpression`](https://developer.apple.com/documentation/foundation/nsregularexpression) syntax; in JSON, write each `\` as `\\`).
- `replace`: the replacement. `$1`, `$2`… insert captured groups; an empty text removes the match; write `\\$` for a literal `$`.

Changes apply the next time the switcher opens. A rule with an invalid expression is skipped and the menu shows a warning; a file that cannot be read keeps the previous rules. The file starts with the built-in rules (Terminal size, Gmail account), which you can change or remove; delete the file to get them back. Extra keys, such as `"note"`, are ignored.

## Install

No prebuilt download yet; build from source. You need macOS 14 or later and Xcode with Swift 6.

```sh
git clone https://github.com/frizeiro/panook.git
cd panook
scripts/build-app.sh
cp -R build/Panook.app /Applications/
open /Applications/Panook.app
```

`scripts/build-app.sh` signs the app with an Apple Development certificate of one team. Pass yours in `TEAM_ID` (`TEAM_ID=ABCDE12345 scripts/build-app.sh`). Your team id is in Xcode › Settings › Accounts, or under Membership on developer.apple.com.

Grant **Accessibility** when asked, then turn on **Launch at Login** from the menu bar icon. The login item points to the app's location, so keep the copy in `/Applications`.

## Permissions and privacy

Panook needs **Accessibility** (System Settings › Privacy & Security › Accessibility). macOS requires it from any app that reads and focuses other apps' windows, and warns strongly because that access is broad. That is why Panook keeps its code open and dependency-free: read it before you trust it.

| What | Used? |
|---|---|
| Accessibility | Yes, to list and focus windows |
| Key presses | Only with Replace ⌘Tab on |
| Screen Recording | Never |
| Network | Never |
| Your files | Never; it only keeps its own rules file |

With **Replace ⌘Tab** on, a keyboard event tap catches Cmd+Tab and Cmd+Shift+Tab; every other key passes through untouched, and the tap exists only while the option is on.

Idle cost, measured with `ps` on an Apple Silicon Mac: about 45 MB of memory right after launch and about 75 MB after two hours of use, with 0% CPU while idle.

## Known limitations

- Finding windows on every Space relies on undocumented macOS functions (see below). If a macOS update breaks them, Panook switches to limited mode and says so in its menu: it then remembers windows as it sees them, so after it starts you visit each Space once and new windows appear on their own afterwards.
- Window names last until the window closes or Panook restarts: macOS gives windows no identity that survives either.
- The shortcut is Option+Tab or Cmd+Tab; other shortcuts are not configurable yet.

## How it works

- `Sources/PanookCore`: pure logic (window order, tabs, title rules, selection), covered by unit tests.
- `Sources/Panook`: the menu bar app: reading and focusing windows through Accessibility, per-app observers, the global shortcut and the switcher panel.
- Public macOS APIs, no dependencies, with one exception: the Accessibility API only lists windows on the current Space, so `Sources/Panook/PrivateWindowFinder.swift` uses undocumented functions (`_AXUIElementCreateWithRemoteToken`, `_AXUIElementGetWindow`, `SLSCopySpacesForWindows`) to find windows on every Space and tell background tabs apart. They are looked up at run time, never linked, need no extra permission, and can be turned off with **Find Windows on All Spaces**; when they are missing or return nothing, Panook falls back to the public API.
- The version is `0.1.<commit count>`, set by `scripts/build-app.sh`.

```sh
swift test                      # unit tests
swift build                     # debug build
scripts/build-app.sh            # signed build/Panook.app
swift scripts/make-icon.swift   # regenerate the app icon
```

The development plan lives in [`docs/planos/`](docs/planos/), in Portuguese.

## Contributing

Issues and pull requests are welcome, translation fixes and new languages included. See [CONTRIBUTING.md](CONTRIBUTING.md). AI coding agents get their instructions from [AGENTS.md](AGENTS.md).

## License

[MIT](LICENSE) © 2026 Felipe Frizeiro
