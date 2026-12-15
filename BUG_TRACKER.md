# Bug tracker

Status values: `open`, `fixed`, `verified`.

## BT-030 Accepting a list invitation did nothing

- Symptom: The other phone showed the invitation. The green check did nothing, and the shared list did not appear.
- Root cause: Accept read `/lists/{listId}` before adding the person to `editors`. The live rules allow that read only for the owner or an editor. The read was denied, the editor write never ran, and the invitation was not deleted.
- Fix: Accept writes the editor fields the invite rule already allows, then deletes the invitation. It does not read the list first. A new share stores the shopping type on the invitation. An older invitation with no type still joins.
- Verification: `test/list_invite_test.dart`. The two phones were not used in this step. Status: `fixed`.

## BT-029 All Shopping kept reading the previous list

- Symptom: Opening All Shopping left the previously open list listening for item changes, and the first open list read every item of every list.
- Root cause: `MainScreen` returned All Shopping without cancelling the `ListProvider` item listener. `syncGlobalDictionary` then read each list's items to seed counts and suggestion titles, even though list cards already store those counts.
- Fix: All Shopping releases the open-list listener unless an edit is open. A missing count is seeded from the open list's snapshot. Other-list titles load when quick add or the edit sheet opens. An item change and its count change write in one batch.
- Verification: `test/list_read_path_test.dart`. All Shopping was not opened on a phone in this step. Status: `fixed`.


## BT-028 The first section tap and the edit sheet appeared without motion

- Symptom: The first tap on a store or category arrow jumped straight to the compact or expanded height. The edit sheet appeared already open instead of sliding up. Quick add suggestions and a few other overlays also appeared at once.
- Root cause: `toggleSectionCompact` wrote the new compact flag before it read the current reveal. `sectionReveal` then returned the destination, so the motion started at the end. `FluidEditSheet` built the overlay only after the item was already open, so `AnimatedPositioned` had no earlier off-screen frame to animate from.
- Fix: The section tap stores the current reveal first, then changes the flag. The compact clock starts on the first tick so a late frame still plays the ease. The edit sheet stays below the screen for one frame, then slides up. Quick add, the axis search title, and the batch title crossfade. Bottom sheets and dialogs use `sheetMotion`.
- Verification: `test/section_compact_test.dart` and `test/appear_transition_test.dart`. The phone was not tapped in this step. Status: `fixed`.

## BT-027 A section arrow moved every section before settling

- Symptom: Tapping a store or category arrow made every section start to expand or collapse. The list then settled so only the tapped section kept moving.
- Root cause: The section tap restarted the shared compact clock. That clock still eased the list-wide reveal from the start of the last whole-list motion. Sections with no own choice follow that reveal, so they jumped and then returned while the tapped section followed its own reveal.
- Fix: `ListProvider` eases the list-wide reveal only while Compact List Layout or the list options switch is moving the whole list. A section tap eases only that section.
- Verification: `test/section_compact_test.dart`. The tap was not repeated on a phone in this step. Status: `fixed`.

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

## BT-017 The status bar disappeared on transparent title bars

- Symptom: The clock and battery were visible on Settings and Shop, and nearly invisible on the open list, Lists, and the store and category pickers.
- Root cause: A transparent title bar is stored as black. Android then paints white status icons, which disappear on the light paper.
- Fix: `AppTheme.statusBar` sets the icon color from the paper brightness. Every title bar uses it, and the app shell does too.
- Verification: `test/app_theme_test.dart`. Not exercised on a phone. Status: `fixed`.

## BT-016 A product word was both the name and a tag

- Symptom: `Pod Juice 55 mg Berry Blast Salt Nic 5 Pack` saved as `Pod Juice Berry Blast Salt Nic`, quantity 5 pk, with tags `55 mg` and `Salt nic`.
- Root cause: The parser left `Salt Nic` in the title and tagged only `55 mg`. The cloud kept those words in `cleanTitle` and also returned `Salt nic` in `extractedTags`. The app merged that tag and did not remove words already in the title.
- Fix: `lib/engine/cloud_result.dart` drops a cloud tag whose words are already in the saved title. `functions/src/categorize.ts` does the same before the result is cached, and the model prompt tells it not to copy title words into tags. The row already on the list is left as saved.
- Verification: `test/cloud_result_test.dart` and `functions/test/categorize.test.ts`. Not exercised on a phone. The function prompt is local until the next deploy. Status: `fixed`.

## BT-015 A middle measurement stayed in the name and salt chose the aisle

- Symptom: `Pod Juice 35 mg Strawberry Icecream Salt Nic 5 Packs` kept `35 mg` in the title and landed in Condiments & Spices.
- Root cause: Measurements were read only from the start or the end, so `35 mg` stayed in the name. The aisle lookup then took the rightmost dictionary word, and `salt` is filed under Condiments & Spices.
- Fix: `lib/engine/item_parser.dart` finds a known unit anywhere. The rightmost pack or other count stays the quantity, and every other measurement is a tag. `dictionaryAisle` uses one dictionary word only when every such word agrees. Disagreeing words are a miss.
- Verification: `test/shopping_parser_test.dart` and `test/shopping_parser_edge_cases_test.dart`. Not exercised on a phone. Status: `fixed`.

## BT-014 A second measurement was dropped instead of tagged

- Symptom: `Naked Watermelon Ice Salt Nic 25 mg 3 pack` saved as the product name with quantity 3 and unit `pk`. `25 mg` was neither in the name nor a tag.
- Root cause: The measurement at the end became the quantity. The next pass removed `25 mg` from the title, then `quantity ??=` and `unit ??=` discarded it because the pack count was already set.
- Fix: `lib/engine/item_parser.dart` keeps the first measurement as the quantity and stores a later real unit as a tag, including `25mg` written against the number.
- Verification: `test/shopping_parser_test.dart`. Not exercised on a phone. Status: `fixed`.

## BT-013 A cloud aisle change made a new item vanish

- Symptom: A new item flashed under Everything Else, then disappeared when the cloud categorizer assigned its aisle.
- Root cause: The cloud result rebuilt the grouped list and left the scroll on the old offset. The flash id did not change, so the list did not follow the row, and the highlight did not play again.
- Fix: `shouldFollowCategoryMove` scrolls to that row and flashes it under the new header when the list is grouped by category and this add is still the one being watched.
- Verification: `test/cloud_result_test.dart`. The scroll and flash were not run on a phone. Status: `fixed`.

## BT-012 Grams was saved as pieces and then dropped from the title

- Symptom: `100 grams of Kesar` first showed as `grams of Kesar - 100 pcs`, then changed to `Kesar - 100 pcs`.
- Root cause: `gram` and `grams` were not units, so the number was a bare count and the fallback unit was `pcs`. The leftover title was sent to the cloud categorizer, which removed the quantity words and did not change the unit. A recognized unit also left a leading `of` in the title.
- Fix: `lib/engine/item_parser.dart` accepts spelled grocery units and a unit glued to the number. `gram` and `grams` display as `grams`. One leading `of` is removed after a real unit. A number with no unit still resolves to `pcs`.
- Verification: `test/shopping_parser_test.dart`. Not exercised on a phone. Status: `fixed`.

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

## BT-018 The list pill on All Shopping was a different size

- Symptom: On All Shopping, the list name pill was wider and sat off the line of the store pill.
- Root cause: The list pill was a flexible child, so it stretched across the leftover width and was centered in the taller pill slot. The store pill hugs its label and uses the badge height.
- Fix: `ListItemCard` builds the list name with the same badge as the store, in the same row.
- Verification: Not opened on a phone. Status: `fixed`.

## BT-019 All Shopping rows did not swipe

- Symptom: Swiping a row on All Shopping did nothing. The same row on one list checks off, edits, or deletes.
- Root cause: The combined view drew `ListItemCard` directly. The swipe actions live on `SwipeActionWrapper`, which only the open list and recent items were using.
- Fix: All rows use `ListItemEntry`. Check-off, edit, and delete write to the item's own list.
- Verification: The gesture was not run on a phone. `flutter test` covers the quick-add destination, not the drag. Status: `fixed`.

## BT-020 All Shopping check-off skipped the collapse

- Symptom: Checking an item off on All Shopping removed the row in the same frame. A single list turns the row green, collapses it, and then the item is recent.
- Root cause: The combined view called `toggle` on the tap. The collapse queue lives on `CheckoffCue`, which only the open list was using.
- Fix: All Shopping queues the check-off. The write happens when the row finishes collapsing. Undo before that write cancels it. Recent Items on that view lists the recent rows from each list.
- Verification: `test/combined_list_test.dart` covers the recent merge. On the emulator, checking Milk off on All Shopping tinted the row green, collapsed it, and listed it under Recent Items as Today with the Groceries pill. Restoring it put Milk back on All Shopping. Status: `fixed`.

## BT-021 Sign out from Profile stayed in the app

- Symptom: Sign out on the Profile tab left the lists on screen.
- Root cause: That button only called `FirebaseAuth.signOut` and popped to the first route. The first route is chosen once at launch and does not listen for auth changes, so it stayed the signed-in shell. Google's own session was also left signed in.
- Fix: Sign out uses `AuthService.signOut` and replaces the stack with the sign-in page.
- Verification: The navigation is the same path the old Lists settings page used. It was not run on a phone, because that signs the account out. Status: `fixed`.

## BT-022 Deleting a list left its items behind

- Symptom: Deleting EmulatorCheck logged a permission error while reading that list's items.
- Root cause: `deleteList` deleted the list document first. Item rules read that parent document, so the cleanup query was denied and the items stayed.
- Fix: The items are deleted while the list still exists. The list document is deleted after that.
- Verification: The order is in `MacroListProvider.deleteList`. It was not run against a live list in this step. Status: `fixed`.

## BT-026 Typing in quick add showed an overflow warning

- Symptom: Typing `sukhi` in the add-item field painted a yellow overflow warning of 16 pixels.
- Root cause: The suggestion under that field puts the category pill and the store pill in a row that cannot shrink. Those pills are wider than the space beside the history icon, so the row paints past the card. The amount depends on the aisle, the store, and the phone width. The add field itself fits in the title plate.
- Fix: Each pill can shrink, and a long label ends in an ellipsis. The suggestion title does the same.
- Verification: `test/quick_add_overflow_test.dart`. A long aisle and store fit a narrow card, and short labels stay whole. Not rechecked on a phone. Status: `fixed`.

## BT-025 The store toast sat behind the keyboard

- Symptom: After typing `Sukhi Samosa from Prabhu Groceries` and pressing Enter, the keyboard stayed open and hid the store toast.
- Root cause: Quick add put focus back on the text field after every add, including the keyboard Done key, so the keyboard never closed.
- Fix: Done unfocuses the field. A suggestion tap still leaves the keyboard open for the next item. Closing the keyboard also leaves quick add, which was already what a keyboard dismiss did.
- Verification: Not pressed on a phone in this step. Status: `fixed`.

## BT-024 A catalog store in the name was saved as a tag

- Symptom: `2% Milk from Aldi` saved as `2% Milk` with Aldi in the tags and the store left at Any.
- Root cause: Quick add only treated a store saved on the list as a store. Aldi is in the grocery catalog, not in the default list stores, so the words after `from` were filed as a tag.
- Fix: Shopping parse includes the catalog with the list's stores. `shoppingKnownStores` does that. Before the dictionary has loaded, a catalog chain is used only when the name says `from`, `at`, or `only`. A spelling already saved on the list is kept. A cloud tag that is only a catalog chain becomes the store.
- Verification: `test/shopping_parser_test.dart`, `test/quick_add_merge_test.dart`, and `test/cloud_result_test.dart`. Not typed on a phone. Status: `fixed`.

## BT-023 A swipe down saved an edit the shopper had not confirmed

- Symptom: Tapping the selected store, then swiping the edit sheet down, wrote that change onto the item.
- Root cause: A downward swipe and a drag past the close line called the same path as Done, so the draft was written before the shopper confirmed it.
- Fix: Those drags close the sheet without writing. When the draft changed, the toast says Changes not saved and Save writes that draft. Done still writes immediately. `resolveEditSheetDrag` decides expand, stay, or dismiss.
- Verification: `test/edit_sheet_drag_test.dart`. The toast was not opened on a phone. Status: `fixed`.
