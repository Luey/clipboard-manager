# Search

Typing in the picker filters the list live; the first match is selected.

## Sub-features

- `search-filter` query narrows to matching items.
- `search-empty` no match shows "No matches".

## How to get to it (user POV)

- Open the picker and type.

## Driving it with cm.sh

Preconditions: baseline seeded.

- **Filter.** Open picker, `cm.sh type "needle"`, then `cm.sh key 36 "option down"`. `cm.sh clip` prints `needle beta` even if it was not the top row.
- **Miss.** Open picker, `cm.sh type "zzzz"`, `cm.sh key 36 "option down"`: clip is unchanged (nothing selected).

## Gotchas

- `snapshot` cannot show typed queries; prove through clipboard effects.
- Open the picker fresh: it resets the query each time.
