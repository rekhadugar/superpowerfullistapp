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
- Checking an item off keeps a history line on that same record. Quick add can put the checked item back on the list, and a name that is already on the list scrolls to the existing row.
- The checkbox in front of a list item is a circle, and the space around it is narrower so more of the name fits on the line.
- Screen titles, row names, sentences, and captions use the same size and weight on every screen, in light and dark.
- List section headings match Shop Mode: small blue uppercase labels near the left edge.
- The space between an item name and its store or category pill is shorter.
- Screen titles are 18 points.
- An item with no store omits the Any pill, and the list scroll height drops by that row.
- On that shorter row, the name and circle sit in the middle, with the same padding above and below.
- Store, category, and tag pills start at the circle, so a long pill has more room on the line.
- The pill icon lines up with the center of the circle.
- Checking an item off shows a green check and a green tint, then the row collapses. Fast taps stay green together and collapse one after another.
- Completed items is now Recent items. An item leaves Recent when it is on the list, restored, or added again.
- The circle's tap area is 15% larger. The icon itself stays the same size.
- Store and category on the edit sheet are one scrolling row of pills. The selected pill is blue and starts the row. Choosing another pill in the row highlights it without moving the row. The header opens a page to pick or add a store or category, with the current one highlighted.
- Reversing a swipe after more than a fifth of that side's color is showing closes the row. The close peeks at about 15% of the other color, then snaps shut. On the delete side, edit and delete count as one strip, and 15% of that strip closes even if the finger has crossed onto the green side.
- Tapping the list title opens a full-width add field. The title and the field share a shorter height and barely rounded corners. Barcode and voice icons sit at the field's right edge as placeholders. The back button and the check button are gone.
- The list title sits centered between the menu and the overflow icon, and the box is a little wider. The add hint starts at the left of the field.
- The Lists tab opens a page of list cards. Tap it again to return to the last list. Each card shows the name, the active count, the total, who the list is shared with, and the last change to the list itself. New List and Settings are on that page. The Everything card does nothing yet.
- The side drawer is gone. The list screen's leading icon toggles compact view.
- Each list on the selection page has a share button. It opens the same share sheet as the list menu.
