# Development plan

## Completed

- Polymorphic list types with two axes, alias labels, and custom types.
- Shared Firestore lists, invitations, and owner versus editor deletion.
- Quick add, dictionary suggestions, batch select, and fluid edit.
- Shopping mode that merges active shopping lists for one store, including learned locations and hide.
- Engineering rules and baseline docs (`.cursorrules`, this file, `ARCHITECTURE.md`, `BUG_TRACKER.md`, `CHANGELOG.md`).

- List and Shop Mode measure title and tag rows through `ItemLayoutEngine`, using `AppConstants` and `FluidGeometry`.
- A shopping trip lives in `ShoppingProvider`. The open list refreshes only when a trip edit belongs to that list.
- Quick add and the edit sheet suggest a misspelled name through `SuggestionRanker`.
- A checked item stays one record. Recent items shows it until it is back on the list. Quick add puts that same record back and drops it from Recent.
- Screen titles, row names, sentences, and captions share one size and weight from `AppTheme`, in light and dark.
- List section headings use the same blue caption style and left inset as a shop aisle heading.
- An item name sits closer to its store or category pill. The scroll cache uses that shorter name band.
- Screen titles are 18 points.
- An item whose store is Any does not show that pill. The scroll cache omits the same row, and the name sits in the middle of that shorter row.
- Pills start at the circle, and the pill icon is centered on that circle. Tag wrap uses that wider line, and the scroll cache uses the resulting row count.
- A check-off shows a green check and tint immediately, then collapses. Queued check-offs collapse one at a time, and the scroll cache follows the shrinking row.
- The circle tap target is 15% larger than the icon. The icon size and the row layout stay the same.
- The edit sheet shows store and category as one scrolling pill row. The header opens a page to pick or add one, and the current choice is highlighted.
- A reverse swipe closes the row once more than a fifth of the open color is showing. On the delete side, the blue and red count together, and 15% of that strip closes even after the finger crosses onto the green side.

## Active

- Search on a list is still a stub in `lib/widgets/main_options_sheet.dart`. Recent items opens from that sheet.

## Upcoming

- Replace the side drawer with a list selection page. The Lists tab toggles it: on a list, the first tap opens the page, and the next tap returns to the last opened list. Coming from Shop or Profile opens that last list. The page keeps the drawer's current lists, grouped by type (Shopping, Movies, Restaurants, and custom types), plus New List. Settings moves with them unless Profile should own it alone. Sharing a list is a later action on this page, not the first slice. An Everything card is a placeholder for shopping items from every list. Each list is a rectangular card with its name, active count, total count, who it is shared with, and when it was last updated. The list screen drops the menu icon. That spot becomes the existing compact-mode toggle.
- Assess the USDA food dictionary and parse it so search is simpler and duplicate names are removed at the source, instead of collapsed only when suggestions are shown.
- Confirm drag, section order, and store routes on a device. Unit tests pass. The gesture has not been exercised on a phone in this session.
- Decide whether group order and aisle paths should sync through Firestore so collaborators share one route.
- Keep `DEVELOPER_HANDOFF.md` aligned when an agent-facing rule changes.

## Working agreement

One cohesive slice at a time. Update the matching doc and `CHANGELOG.md` in that slice. Run `flutter test` and `flutter analyze` before committing code.
