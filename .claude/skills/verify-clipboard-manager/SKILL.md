---
name: verify-clipboard-manager
description: Launch and drive the ClipboardManager macOS menu-bar app (⇧⌘V picker, clipboard history) to prove a change works in the real app. Use after changing anything in Sources/ClipboardManager, before claiming a feature works.
---

# Verify ClipboardManager

Surface: a menu-bar-only (LSUIElement) AppKit/SwiftUI app. The user touches the system clipboard, the **⇧⌘V** floating picker, and `~/Library/Application Support/ClipboardManager/history.json`. All driving goes through `cm.sh` next to this file (run from anywhere; paths resolve from the script).

Read `features/README.md` first, then the matching feature file.

## Isolation: read this first

The app has **no data-dir or port override**: history path, the ⇧⌘V hotkey and the system clipboard are all shared with the user's real installed instance (`/Applications/ClipboardManager.app`, usually running). Two instances would fight over `history.json`. So:

- `launch` backs the user's data dir up to `~/.cache/cm-verify/data-backup`, **quits the user's instance**, starts an empty debug build. `stop` restores the data and relaunches their app. Always run `stop`, even after failures. Confirm with the user before the first `launch` of a session.
- Driving **overwrites the user's clipboard**. Save it first (`pbpaste > /tmp/clip.bak`) and restore after `stop`. Only text is covered by that.
- Never drive a process `doctor` marks NOT OURS. Never kill by name; `stop` kills only the pid it recorded.

## Launch

```bash
.claude/skills/verify-clipboard-manager/cm.sh launch
```
Runs `swift build` (debug), starts `.build/.../ClipboardManager` in the background, empty history. Ready = prints `ready: pid …`. Log: `artifacts/latest/app.log` (a line "already registered" means the hotkey is taken: another instance is up).

## Doctor (read-only, run first whenever something looks off)

```bash
cm.sh doctor
```
Shows processes (ours vs not), item count, leftover backup (means a prior run didn't stop), and Accessibility trust of the shell. Key sending (`key`, `type`) fails with "not allowed to send keystrokes (1002)" unless the `ax trust` line is `true`; if false, tell the user to grant their terminal/Claude app Accessibility.

## Drive

Clipboard in: `cm.sh copy-text "s"`, `copy-rich "<b>html</b>" "plain"`, `copy-image file.png` (each waits for the 0.4 s poll). Open picker: `cm.sh key 9 "command down, shift down"` (⇧⌘V). Keys go to the focused picker panel: `key 125` ↓, `key 126` ↑, `key 36` ↵, `key 36 "option down"` ⌥↵ (copy only), `key 36 "command down"` ⌘↵, `key 51 "command down"` ⌘⌫, `key 53` esc, `type "needle"` search. **Never press plain ↵ or ⌘1–9** (they send ⌘V into whatever app is frontmost); use ⌥↵ to select.

Observe: `cm.sh clip` (clipboard text), `clip-types`, `history` (newest first: index, kind, rich flag, source app, text), `snapshot name` (PNG of the picker).

## Evidence

Goes to `artifacts/latest/` (gitignored; `CM_ARTIFACTS=dir` overrides; copy to a dated dir to keep a run). Proof standard: do the real keypress path, then capture state before and after: `history` and `clip` output are the side-effect proof; `snapshot` is the visual proof. `screencapture` and the computer-use tools do **not** work (no Screen Recording grant; the debug binary has no bundle id), hence `snapshot`, which uses the app's own `--snapshot` flag in a second short-lived read-only process. It renders a freshly reset picker (no search text, selection moves to row 3 in `.2.png`), so it cannot show live search results: prove search by `history`/`clip` effects instead (e.g. search then ⌥↵ and check `clip`).

## Cleanup

```bash
cm.sh stop
```
Kills our pid, restores the user's history, relaunches their app. Evidence is kept. Then restore the user's clipboard.

## Not covered

Auto-paste (needs Accessibility for the app and a target app), Launch at Login, menu-bar menu clicks, concealed-type skipping from a real password manager.
