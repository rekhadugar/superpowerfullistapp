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
- A checked item stays one record. Its check-offs stay on the completed screen, and quick add can put that same record back on the open list.
- Screen titles, row names, sentences, and captions share one size and weight from `AppTheme`, in light and dark.
- List section headings use the same blue caption style and left inset as a shop aisle heading.
- An item name sits closer to its store or category pill. The scroll cache uses that shorter name band.
- Screen titles are 18 points.
- An item whose store is Any does not show that pill. The scroll cache omits the same row, and the name sits in the middle of that shorter row.
- Pills start at the circle. Tag wrap uses that wider line, and the scroll cache uses the resulting row count.

## Active

- Search on a list and "view checked items" are still stubs in `lib/widgets/main_options_sheet.dart`.

## Upcoming

- Assess the USDA food dictionary and parse it so search is simpler and duplicate names are removed at the source, instead of collapsed only when suggestions are shown.
- Confirm drag, section order, and store routes on a device. Unit tests pass. The gesture has not been exercised on a phone in this session.
- Decide whether group order and aisle paths should sync through Firestore so collaborators share one route.
- Keep `DEVELOPER_HANDOFF.md` aligned when an agent-facing rule changes.

## Working agreement

One cohesive slice at a time. Update the matching doc and `CHANGELOG.md` in that slice. Run `flutter test` and `flutter analyze` before committing code.
