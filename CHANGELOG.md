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
