# Development plan

## Completed

- Polymorphic list types with two axes, alias labels, and custom types.
- Shared Firestore lists, invitations, and owner versus editor deletion.
- Quick add, dictionary suggestions, batch select, and fluid edit.
- Shopping mode that merges active shopping lists for one store, including learned locations and hide.
- Engineering rules and baseline docs (`.cursorrules`, this file, `ARCHITECTURE.md`, `BUG_TRACKER.md`, `CHANGELOG.md`).

- List and Shop Mode measure title and tag rows through `ItemLayoutEngine`, using `AppConstants` and `FluidGeometry`.
- A shopping trip lives in `ShoppingProvider`. The open list refreshes only when a trip edit belongs to that list.

## Active

- Split the large screens after `ShoppingProvider`. Spelling correction comes after that split.
- Search on a list and "view checked items" are still stubs in `lib/widgets/main_options_sheet.dart`.

## Upcoming

- Add spelling-tolerant suggestions. Quick add currently matches only the start of a name, and the edit sheet matches only an exact substring. Neither corrects a misspelling.
- Assess the USDA food dictionary and parse it so search is simpler and duplicate names are removed at the source, instead of collapsed only when suggestions are shown.
- Confirm drag, section order, and store routes on a device. Unit tests pass. The gesture has not been exercised on a phone in this session.
- Decide whether group order and aisle paths should sync through Firestore so collaborators share one route.
- Keep `DEVELOPER_HANDOFF.md` aligned when an agent-facing rule changes.

## Working agreement

One cohesive slice at a time. Update the matching doc and `CHANGELOG.md` in that slice. Run `flutter test` and `flutter analyze` before committing code.
