# Select and copy

Open the picker, move the selection, and put an item back on the clipboard (moving it to the top).

## Sub-features

- `select-open` ⇧⌘V opens the picker.
- `select-nav` ↓/↑ move the selection.
- `select-copy` ⌥↵ copies the selected item and closes the picker.
- `select-plain` ⌘↵ writes plain text only.

## How to get to it (user POV)

- Press ⇧⌘V; or choose "Open Clipboard History" from the menu-bar icon (not driven).

## Driving it with cm.sh

Preconditions: baseline seeded; clipboard currently `needle beta`.

- **Open.** `cm.sh key 9 "command down, shift down"`.
- **Navigate + copy.** `cm.sh key 125` twice, then `cm.sh key 36 "option down"`. `cm.sh clip` prints `alpha plain text`; `cm.sh history` row 0 is alpha plain text. (Proven in the original run.)
- **Visual.** `cm.sh snapshot picker` and view `picker.1.png`: rows, preview, footer with key hints.
- **Plain.** Open, ↓ to `bold rich`, `key 36 "command down"` would paste (⌘↵ pastes); skip, since it sends ⌘V. Verify plain via the store only if Accessibility is withheld from the app (beep, text still on clipboard).

## Gotchas

- ⌘↵ and ↵ also send ⌘V to the frontmost app when the app has Accessibility.
- Picker closes on losing key focus; reopen before each recipe.
