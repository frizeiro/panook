# Panook

**The cozy window switcher for macOS.**
Cmd+Tab between windows, not apps. Tiny, open source, no screen recording.

> *Panook* = **pane** (a window) + **nook** (a cozy little corner): the corner where all your windows stay within reach.

Two Safari windows and two Terminal windows? macOS's Cmd+Tab only knows about apps. Panook lists **every window of every app** in one place and jumps straight to the one you pick.

## Usage

| Keys | What happens |
|---|---|
| `⌥ Option` + `Tab` (quick tap) | Jumps back to the previous window, no panel |
| Hold `⌥ Option`, press `Tab` | Shows the list; each `Tab` moves down |
| `⌥ Option` + `⇧ Shift` + `Tab` | Moves up |
| `↑` `↓` `←` `→` | Move the selection |
| Release `⌥ Option` or press `Return` | Switches to the selected window |
| `Esc` | Cancels |
| Click a row | Switches to that window |

The native Cmd+Tab keeps working as usual. To use **Cmd+Tab** for Panook instead, turn on **Replace ⌘Tab** in the menu bar icon; the same keys then work with Cmd in place of Option. Panook catches Cmd+Tab with a keyboard event tap that sees each key press and lets every key other than Cmd+Tab pass through untouched; the tap only exists while the option is on.

**Rename windows** from the menu bar icon (Rename Windows…) to give a window a name shown instead of its title, for as long as the window exists.

## Why another switcher?

- **Small enough to read.** About 1,400 lines of commented Swift, no dependencies. You can audit everything you grant access to.
- **No Screen Recording permission.** Panook shows icons and titles, not thumbnails.
- **Idle means idle.** No polling while you are not switching. Measured with `ps` right after launch on an Apple Silicon Mac: about 45 MB of memory and 0% CPU.
- **Public APIs only.** No private frameworks.

## Permissions

Panook needs **Accessibility** access (System Settings › Privacy & Security › Accessibility). macOS requires it from any app that reads and focuses other apps' windows, and it shows a strong warning when you grant it, because that access is broad. That is exactly why Panook keeps its code short and open: read it before you trust it.

Panook does **not** ask for Screen Recording, Input Monitoring, network access or any data of yours.

## Install

There are no prebuilt releases yet. Build it yourself:

```sh
git clone <this repository>
cd Panook
scripts/build-app.sh       # builds build/Panook.app
open build/Panook.app
```

`scripts/build-app.sh` signs the app with the maintainer's Apple Development identity. To build with your own, change `TEAM_ID` at the top of the script to your team id (`security find-identity -v -p codesigning` lists your identities).

Copy `build/Panook.app` to `/Applications` and open it from there, then turn on **Launch at Login** from the menu bar icon. The login item points to the app's location, so it stops working if that copy is moved or deleted.

Requires macOS 14 or later and Xcode with Swift 6.

## Known limitations

- The Accessibility API only lists windows on the current Space, so Panook remembers every window it has seen. Windows on Spaces you have not visited since Panook started appear after your first visit there; with Launch at Login this is rarely noticeable.
- Windows are ordered by when you last used them, across Spaces and inside the same app; minimized windows come last.
- The shortcut is fixed to Option+Tab for now.

## Development

```sh
swift test                 # unit tests of PanookCore
swift build                # debug build of the app
```

- `Sources/PanookCore`: pure logic (ordering, selection), fully unit tested.
- `Sources/Panook`: AppKit, Accessibility and the global hot key.
- `docs/planos/`: development plan (Portuguese).

## License

[MIT](LICENSE) © 2026 Felipe Frizeiro
