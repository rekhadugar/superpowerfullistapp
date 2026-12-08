# Bug tracker

Status values: `open`, `fixed`, `verified`.

## BT-001 Item drag snapped back or landed in the wrong section

- Symptom: Drag-and-drop, section order, and list order disagreed.
- Root cause: Item ranks could be tied, so a midpoint write did not move the row. Section order lived in settings and was copied into the open list only when leaving type settings. List reorder mapped a filtered index onto the global list and adjusted the Flutter index twice. `onReorder` and `onReorderItem` do not use the same index.
- Fix: `lib/engine/reorder_engine.dart` plans the drop from the `onReorderItem` index, respaces a section when the gap is not strict, and reorders lists only inside that type's slots. The open list reads group order from `SettingsProvider` while it builds.
- Verification: `test/reorder_engine_test.dart`. Device gesture not run. The code is in the working tree and is not committed. Status: `fixed`.

## BT-002 Shopping trip used one category order for every store

- Symptom: Costco and Target could not have different aisle routes.
- Root cause: Shop Mode sorted categories from a single `preferredCategoryOrder` list, and that list was not loaded until settings were closed.
- Fix: `lib/engine/aisle_path.dart` and `SettingsProvider` store a route per store. Shop Mode sorts with `compareByAislePath`. The route editor is `lib/screens/store_aisle_path_screen.dart`.
- Verification: `test/aisle_path_test.dart`. The code is in the working tree and is not committed. Status: `fixed`.

## BT-003 Z-A sort was discarded after the engine ran

- Symptom: `SortMode.za` exists and is not shown in the options sheet. Any future use would lose its order.
- Root cause: `_buildDisplayList` sorted every non-A-Z result again by `globalCustomOrder`.
- Fix: Non-grouped modes now keep the `SortModeEngine` result.
- Verification: No dedicated Z-A test, and the mode is still hidden. The code is in the working tree and is not committed. Status: `fixed`.
