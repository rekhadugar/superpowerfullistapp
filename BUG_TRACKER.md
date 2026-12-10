# Bug tracker

Status values: `open`, `fixed`, `verified`.

## BT-001 Item drag snapped back or landed in the wrong section

- Symptom: Drag-and-drop, section order, and list order disagreed.
- Root cause: Item ranks could be tied, so a midpoint write did not move the row. Section order lived in settings and was copied into the open list only when leaving type settings. List reorder mapped a filtered index onto the global list and adjusted the Flutter index twice. `onReorder` and `onReorderItem` do not use the same index.
- Fix: `lib/engine/reorder_engine.dart` plans the drop from the `onReorderItem` index, respaces a section when the gap is not strict, and reorders lists only inside that type's slots. The open list reads group order from `SettingsProvider` while it builds.
- Verification: `test/reorder_engine_test.dart`. Device gesture not run. Status: `fixed`.

## BT-002 Shopping trip used one category order for every store

- Symptom: Costco and Target could not have different aisle routes.
- Root cause: Shop Mode sorted categories from a single `preferredCategoryOrder` list, and that list was not loaded until settings were closed.
- Fix: `lib/engine/aisle_path.dart` and `SettingsProvider` store a route per store. Shop Mode sorts with `compareByAislePath`. The route editor is `lib/screens/store_aisle_path_screen.dart`.
- Verification: `test/aisle_path_test.dart`. Status: `fixed`.

## BT-004 Added items never appear for a guest

- Symptom: After Continue as Guest, items added from the list do not show up.
- Root cause: `MacroListProvider` loaded lists once at startup, before sign-in, and never tried again. `addItem` wrote the item to Firestore and left `_items` unchanged, so the screen kept rendering the empty list.
- Fix: List loading starts from the auth state listener. `addItem` inserts the item locally and keeps it until the snapshot confirms it. Guest sign-in opens `RootNavigationScreen`.
- Verification: `test/pending_items_test.dart`. Needs a fresh guest run on the phone. Status: `fixed`.

## BT-005 Quick add repeats the same item name

- Symptom: Typing "milk" shows Milk several times.
- Root cause: The USDA import keeps only the text before the first comma, so many source rows become the title "Milk". `List.toSet()` does not treat those maps as equal, and `DictionaryService.searchItems` returned the first 8 raw rows.
- Fix: `collapseSuggestionsByTitle` keeps one row per title before the suggestion limit. The dictionary build script now dedupes by title as well.
- Verification: `test/suggestion_collapse_test.dart`. Status: `fixed`.

## BT-006 Checked items were missing from quick add and added again as new rows

- Symptom: After checking an item off, typing its name did not offer that item. Adding it created a second record, and the completed list could no longer show the earlier check once the item was active again.
- Root cause: Quick add searched only the food dictionary. `addItem` ignored completed rows, so a matching checked item was not reused. The completed screen was the item's current flag, which has to be cleared to put the item back on the list.
- Fix: Each check-off is appended to the item's `completionLog`. The completed screen reads that log. `decideItemReuse` flashes an active match, reactivates a checked match, or creates a record. Quick add ranks this list's items ahead of the dictionary.
- Verification: `test/item_reuse_test.dart`, `test/quick_add_merge_test.dart`, `test/completion_history_test.dart`. Not exercised on a phone. Status: `fixed`.

## BT-007 Check-off jumped to completed with no response

- Symptom: Tapping the circle moved the item to Completed in the same frame. Fast taps on several circles did the same, with no check, tint, or collapse.
- Root cause: `toggleCompletion` and `toggleShoppingItemsCompletion` wrote the item complete and dropped it from the visible list on the tap.
- Fix: `CheckoffCue` tints every tapped row immediately and collapses one row at a time. The write happens when that row finishes collapsing. Undo before the write cancels the row. The scroll cache uses the shrinking height.
- Verification: `test/checkoff_cue_test.dart` and the collapsing-row case in `test/item_layout_engine_test.dart`. The motion was not run on a phone. Status: `fixed`.

## BT-008 A reverse swipe opened the other action

- Symptom: After opening the green check side, a fast swipe back opened Delete. The other way, a left-to-right swipe still checked the item off until the blue and red strip looked about 30% open.
- Root cause: The 15% rule already measured the blue and red as one strip. Once the finger crossed onto the green side, the release applied flick momentum and checked the item off before that rule could close the row. The close rule only ran while the finger was still on the blue and red, so the strip had to be open further before a reverse swipe stayed there.
- Fix: A rightward release closes first whenever that combined strip is at least 15% open, including after the finger has crossed onto the green side. The row peeks at about 15% of the green, then snaps shut.
- Verification: `test/swipe_reverse_test.dart`. The gesture was not run on a phone. Status: `fixed`.

## BT-003 Z-A sort was discarded after the engine ran

- Symptom: `SortMode.za` exists and is not shown in the options sheet. Any future use would lose its order.
- Root cause: `_buildDisplayList` sorted every non-A-Z result again by `globalCustomOrder`.
- Fix: Non-grouped modes now keep the `SortModeEngine` result.
- Verification: No dedicated Z-A test, and the mode is still hidden. Status: `fixed`.

## BT-009 Leaving shopping settings put auto-categorized items in Everything Else

- Symptom: An item placed in a canonical aisle (for example Produce) was moved to Everything Else after closing type settings, when that aisle name was missing from the saved category list.
- Root cause: `syncWithGlobalSettings` treated every category outside the saved group list as an orphan and rewrote it to Everything Else. Empty canonical aisles are hidden on the list, so the saved list could lag the 22 aisle names.
- Fix: `categorySurvivesSettingsSync` keeps a category that is on the active list or is one of the 22 canonical aisles. Startup merges any missing canonical aisles into the saved shopping categories and leaves custom aisles, including a legacy Dairy group, in place.
- Verification: `test/shopping_parser_test.dart`. Not exercised on a phone. Status: `fixed`.

## BT-012 Quick add showed long taxonomy keys and dropped a typed amount

- Symptom: Typing `tom` suggested prepared-food lines instead of tomato. Typing `mil` missed milk. `2 lbs tom` and `Costco yog` suggested nothing, and choosing a row dropped the amount and the store. A personal item with a custom aisle came back as Everything Else.
- Root cause: Suggestions were the raw dictionary keys in alphabetical order, and the ranker compared the whole field, including a leading quantity or store. The save path categorized a shopping tap again and replaced an aisle that was not in the dictionary.
- Fix: `buildQuickAddSuggestions` matches the item text, ranks this list and Tier 1 overrides ahead of the dictionary, and keeps the typed amount and store on the chosen row. A custom aisle is saved as the shopper's choice. Dictionary titles are title case.
- Verification: `test/quick_add_merge_test.dart` and `test/suggestion_ranker_test.dart`. Not exercised on a phone. Status: `fixed`.

## BT-011 A store name or a broken plural stole the aisle

- Symptom: `Brussels sprouts`, `Giant marshmallows`, and `Apple Watch band` could be treated as a store or as Produce. `Canned peaches` looked up `peache`. `1/2 gallon` was read as a date, and `2 12-pack` dropped the pack size into the unit.
- Root cause: Store matching ran on any bounded name, including dictionary phrases and size words such as `giant`. Aisle lookup used the first food word, so `apple` beat `watch`. The singularizer dropped a trailing `s` from `peaches`, and the quantity pass treated a slash or a leading count as the amount.
- Fix: `lib/engine/item_parser.dart` and `lib/engine/store_match.dart` take a store only with a cue when the name is ambiguous, and only when a real title remains. `lib/engine/shopping_resolution.dart` lets frozen, canned, dried, and pet words win before a single food word, and skips produce when a later word is a device. `lib/engine/dictionary_key.dart` and `functions/src/dictionaryKey.ts` keep `grits` and turn `peaches` into `peach`. The hosted dictionary is version 2 so those stems match.
- Verification: `test/shopping_parser_edge_cases_test.dart`, `test/shopping_parser_test.dart`, `test/taxonomy_aisle_map_test.dart`, and `functions/test/categorize.test.ts`. A guest read of the live manifest returned version 2 and the gzip hash matched. Status: `fixed`.

## BT-010 An empty override snapshot cleared aisles saved on the device

- Symptom: A manual aisle choice could disappear if the category-override listener received a snapshot that did not yet contain that choice.
- Root cause: The listener replaced the in-memory map with the snapshot documents. A local save that Firestore had not confirmed, and an empty first snapshot, were both dropped.
- Fix: `mergeOverrideSnapshot` keeps the device map, applies the snapshot on top, and keeps an unconfirmed edit ahead of both.
- Verification: `test/shopping_parser_test.dart`. Status: `fixed`.
