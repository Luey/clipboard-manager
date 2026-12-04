# ClipboardManager verification map

Maintained source for what to verify. Read before driving, then use the feature file.

## Baseline preconditions

- `cm.sh doctor` shows our pid, no foreign process, no leftover backup. `cm.sh launch` done (empty history).
- Seed in this order (newest ends up first): `copy-text "alpha plain text"`, `copy-rich "<b>bold</b> rich" "bold rich"`, `copy-text "needle beta"`. `cm.sh history` then lists needle beta, bold rich (rich), alpha plain text.
- Picker opens with `cm.sh key 9 "command down, shift down"`.

## Driving conventions

- Never press plain ↵ or ⌘1–9 (they paste into the frontmost app). Use ⌥↵.
- Close the picker with esc between recipes. Re-seed if a recipe deleted items.
- Capture `history` and `clip` before and after each action.

## Features

- [Capture](./capture.md): copies are recorded with kind, formatting, dedupe.
- [Select and copy](./select-copy.md): navigate and ⌥↵ / ⌘↵ back to the clipboard.
- [Search](./search.md): typing filters the list.
- [Delete](./delete.md): ⌘⌫ removes an item.
