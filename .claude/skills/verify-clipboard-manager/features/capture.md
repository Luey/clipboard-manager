# Capture

Anything copied is recorded in history within ~0.4 s: text, rich text, images, Finder files; duplicates move to the top.

## Sub-features

- `capture-text` plain text is stored.
- `capture-rich` text with HTML keeps formatting (`rich` flag).
- `capture-dedupe` re-copying existing text moves it to the top without a duplicate.
- `capture-image` a PNG is stored as an image item.

## How to get to it (user POV)

- Copy anything in any app.

## Driving it with cm.sh

Preconditions: baseline seeded.

- **Text.** `cm.sh copy-text "gamma"` then `cm.sh history`: row 0 is `text - … 'gamma'`.
- **Rich.** Baseline row `bold rich` shows `rich`.
- **Dedupe.** `cm.sh copy-text "alpha plain text"`; history still has 3 + gamma items, alpha is row 0.
- **Image.** `cm.sh copy-image artifacts/latest/picker.1.png` (run `snapshot` first) then `history`: row 0 kind `image`; `images/` in the data dir gains a file.

## Gotchas

- Wait for the poll: `copy-*` already sleeps 0.8 s, `history` another 0.8 s (save debounce 0.5 s).
- Source app shows as whatever was frontmost (e.g. Claude), not the script.
