# Changelog

## Unreleased

### Added

- `.cursorrules` and an always-on Cursor rule for root-cause diagnosis, layer boundaries, batch scope, tests, living docs, and Conventional Commits.
- Baseline specs: `ARCHITECTURE.md`, `DEVELOPMENT_PLAN.md`, `BUG_TRACKER.md`, and this changelog.

### Fixed

- Adding an item in guest mode updates the open list immediately. List loading starts after sign-in instead of before it.
- Quick add suggestions show each item name once. Repeated USDA rows such as Milk collapse to a single choice.
- List and Shop Mode measure title and tag rows through `ItemLayoutEngine`, using `AppConstants` and `FluidGeometry`.
- A shopping trip is owned by `ShoppingProvider`, separate from the open list.
- Undo toasts and quick-add suggestions are shared widgets. The toast height and padding come from `AppConstants`.
- The type editor is `TypeDetailScreen`. Edit-sheet units, tags, and chip rows come from `EditChoiceEngine`.
- List rows, trip rows, the store picker, and the pinned section title are their own widgets.
- Edit-sheet fields and chips are `EditFloatingField`, `EditChoiceChip`, and `EditSuggestionChip`. Their sizes live on `AppConstants`, including the chip width the row measurer uses.
- Quick add and the edit sheet suggest a name when the typed word is a prefix or one or two edits away, and the first letter matches. `mlik` suggests Milk. `ilk` does not.
