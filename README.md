# Clipboard Manager

A small menu-bar clipboard history for macOS, in the spirit of Raycast's Clipboard History.

- Records text, images, and copied files (from Finder) as you copy them
- **⇧⌘V** opens the picker from anywhere
- Search by typing, move with **↑ / ↓** (or ⌃N / ⌃P), preview on the right
- **↵** pastes into the app you were in, **⌘↵** pastes as plain text, **⌥↵** only copies,
  **⌘1–9** pastes the nth item, **⌘⌫** deletes an item, **esc** closes
- Text keeps its formatting (RTF / HTML) when pasted with **↵**; for files, **⌘↵** pastes their paths
- Each entry shows the icon of the app it was copied from (as a corner badge on images and files)
- Copying something already in the history moves it to the top instead of duplicating it
- Skips items marked concealed/transient (password managers such as 1Password)
- Keeps the last 500 items in `~/Library/Application Support/ClipboardManager`

## Build and run

Requires macOS 13+ and the Xcode command line tools.

```bash
./scripts/build-app.sh --install
```

This builds `build/ClipboardManager.app`, copies it to `/Applications`, and launches it.
Drop `--install` to build only. During development you can also run `swift run ClipboardManager --show`.

## Permissions

Auto-paste sends a ⌘V keystroke, which needs **Accessibility** access
(System Settings → Privacy & Security → Accessibility). Without it, ↵ still puts the
item on the clipboard and you paste it yourself.

The build is signed without a certificate (ad-hoc), but macOS identifies it by its bundle ID
rather than by the exact build. That way the Accessibility grant survives rebuilds. To sign with
a real identity instead, run `SIGN_IDENTITY="Apple Development: …" ./scripts/build-app.sh --install`.

Launch at Login is in the menu-bar menu.

## Icon

The app icon is drawn in code by `scripts/make-icon.swift`. Run `./scripts/make-icon.sh` to regenerate
`Resources/AppIcon.icns`. The menu-bar icon is a matching template image in
`Sources/ClipboardManager/MenuBarIcon.swift`.
