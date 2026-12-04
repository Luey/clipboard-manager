# Delete

⌘⌫ removes the selected item from history and disk.

## Sub-features

- `delete-item` the selected item disappears and selection moves on.

## How to get to it (user POV)

- Open the picker, select an item, press ⌘⌫.

## Driving it with cm.sh

Preconditions: baseline seeded.

- **Delete.** Open picker, `cm.sh key 51 "command down"`, `cm.sh history`: the former row 0 is gone, 2 items remain.

## Gotchas

- Mutates the baseline: re-seed before other recipes.
