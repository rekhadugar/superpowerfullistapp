# Development plan

## Completed

- Polymorphic list types with two axes, alias labels, and custom types.
- Shared Firestore lists, invitations, and owner versus editor deletion.
- Quick add, dictionary suggestions, batch select, and fluid edit.
- Shopping mode that merges active shopping lists for one store, including learned locations and hide.
- Engineering rules and baseline docs (`.cursorrules`, this file, `ARCHITECTURE.md`, `BUG_TRACKER.md`, `CHANGELOG.md`).

## Active

- Ordering fixes are written in the working tree and covered by `test/reorder_engine_test.dart` and `test/aisle_path_test.dart`. They are not committed yet. See `BUG_TRACKER.md`.
- Name the next product feature after that ordering slice lands. Search on a list and "view checked items" are still stubs in `lib/widgets/main_options_sheet.dart`.

## Upcoming

- Confirm drag, section order, and store routes on a device. Unit tests pass. The gesture has not been exercised on a phone in this session.
- Decide whether group order and aisle paths should sync through Firestore so collaborators share one route.
- Keep `DEVELOPER_HANDOFF.md` aligned when an agent-facing rule changes.

## Working agreement

One cohesive slice at a time. Update the matching doc and `CHANGELOG.md` in that slice. Run `flutter test` and `flutter analyze` before committing code.
