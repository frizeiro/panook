# Panook

**The cozy window switcher for macOS.**
Cmd+Tab between windows, not apps. Tiny, open source, no screen recording.

> *Panook* = **pane** (a window) + **nook** (a cozy little corner): the corner where all your windows stay within reach.

🚧 Work in progress. See [`docs/planos/PLANO_PANOOK.md`](docs/planos/PLANO_PANOOK.md).

## Build

Requires macOS 14+ and Xcode (Swift 6).

```sh
swift test                 # core tests
scripts/build-app.sh       # builds and signs build/Panook.app
open build/Panook.app
```

## License

[MIT](LICENSE) © 2026 Felipe Frizeiro
