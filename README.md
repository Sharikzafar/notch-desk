# Notch Desk

A small, local-first macOS utility that turns the top of your screen into a compact work dashboard.

**Version 0.4 — source-only beta.** This is experimental software, not a notarized release. The current build targets Apple Silicon and macOS 14 or newer. It was developed and tested on an Apple Silicon Mac; other machines and display arrangements are not yet verified.

## What it does

- Camera-aligned status wings on notched displays; a compact panel below the menu bar on other displays.
- Clock, battery percentage and charging status.
- A 25-minute or 5-minute focus timer, start/pause/reset.
- A plain-text clipboard shelf: manually capture, copy and clear the five most recent captured entries.
- A text scratchpad saved locally in the app's preferences.

Hover near the notch for a short dwell to open the panel. Move away to collapse unless it is pinned or has keyboard focus. Click the closed panel to pin it open, or use the status bar item. Collapse or quit from the panel menu. Reduced Motion is respected for the expand and collapse transitions.

## Build from source

You need an Apple Silicon Mac, macOS 14 or newer, and a working Swift toolchain (Xcode or Command Line Tools).

```sh
chmod +x scripts/*.sh
./scripts/test-core.sh
./scripts/build.sh
open "Build/Notch Desk.app"
```

The build is locally ad-hoc signed. Notch Desk has no Developer ID signing/notarization, so do not bypass any macOS security warning. The app does not install itself, add a launch-at-login item or require special privacy permissions. If your Mac blocks the app, stop and review its provenance.

Optional isolated AppKit pasteboard tests (requires an interactive macOS user session):

```sh
./scripts/test-clipboard.sh
```

## Privacy and limitations

Notch Desk has no accounts, network calls, analytics or third-party runtime libraries. It reads clock, battery and pointer location from macOS. Clipboard capture is explicit, operates on plain text and stores contents in process memory only, up to five entries of 8,000 characters each. Clear removes the in-app shelf, not the system clipboard. Explicitly marked concealed, transient or password-manager pasteboard types are ignored, but **not every application labels sensitive text**: never capture passwords, tokens or private information. The scratchpad persists through UserDefaults on the Mac; it is not designed as encrypted secret storage. Do not put credentials there. Copying an item intentionally replaces the current clipboard.

The main panel is positioned using native NSScreen geometry. It has fixed-canvas SwiftUI morphing rather than per-frame native window resizes. Motion varies by device and display. Multi-display layouts, Intel machines, international keyboards, accessibility scenarios and app behavior outside the development Mac are unverified.

## Status and contributing

Source-only beta: no installer or app binary is included. A fresh Apple Silicon build and model tests passed, and the ad-hoc signature verified. Full live interaction and final motion quality remain under evaluation. See CONTRIBUTING.md for testing and issue reports. Licensed under [MIT](LICENSE).

## Acknowledgments

Native notch geometry and hover behavior were informed by the public NotchKit documentation ([NotchKit](https://github.com/aishwaryaashok14/notch-kit)). The implementation uses Apple system frameworks and SF Symbols; it does not include the NotchKit package, competitor source code, logos or bundled third-party assets. Notch Desk is unaffiliated with Apple, NotchKit or Notchfy.


Developed with AI assistance under the direction of Sharik Zafar. Feedback and reproducible issues are welcome.
