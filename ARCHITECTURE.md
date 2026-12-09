# Listicle architecture

Listicle is a Flutter app for shared lists. Shopping lists can be merged into one store trip. This document is the design spec. Implementation lives under `lib/`. Agent constraints live in `DEVELOPER_HANDOFF.md`. The Firestore shape lives in `FIRESTORE_DB_SCHEMA.md`.

## Layers

| Directory | Responsibility |
| --- | --- |
| `lib/models/` | `ListItem`, `MacroList`, `AppListType`, `GroupConfig` |
| `lib/engine/` | Sort, reorder, aisle path, shopping aggregation, sticky-header math |
| `lib/services/` | Auth, dictionary, migration |
| `lib/providers/` | `ListProvider`, `ShoppingProvider`, `MacroListProvider`, `SettingsProvider`, `ThemeProvider` |
| `lib/screens/` and `lib/widgets/` | Rendering and gestures |
| `lib/theme/` | `AppConstants` geometry and `AppTheme` styling. Text has four roles: screen title 18, row title 16, body 14, caption 12. Light and dark use the same weights. |

Widgets receive data through constructor parameters. They do not read providers when the caller can pass the value. Screens and providers own navigation and writes. `ListItemEntry` is a row in the open list and in recent items. `ShoppingItemTile` is a row on a trip. `ShoppingStorePicker` chooses the store. `StickyPhantomHeader` is the pinned section title. `ActionToast` is the undo bar for the list, a trip, and recent items. Its height and padding live on `AppConstants`. `SettingsScreen` lists types. `TypeDetailScreen` edits one type's lists and groups. `EditChoiceEngine` chooses edit-sheet units, tags, and which chips fit. Store and category choices are one scrolling row. The current choice starts that row and is highlighted. Picking another pill in the row highlights it and leaves the order in place. The header opens `AxisSelectorScreen` to pick or add a choice. `EditChoiceChip` paints those chips from the same `AppConstants` widths. `SuggestionRanker` orders quick add and edit-sheet names: a prefix of the name or of one of its words comes first, then a spelling correction within one edit for 3 to 5 letters and two edits after that. The compared word has to start with the same letter. Quick add scores this list's items first, including checked ones, then the collapsed dictionary, and keeps 8 rows. A dictionary name already on the list is not shown again.

## List model

A `MacroList` has a `typeId`. Each `AppListType` has two axes. For shopping those labels are Stores and Categories. Items store the axis values on `type` and `category`.

Item position uses three fractional ranks: `categoryOrder`, `typeOrder`, and `globalCustomOrder`. Section order for the open list comes from `SettingsProvider` group lists. List order is `MacroList.displayOrder`.

Checking an item off appends a `completionLog` entry on that same item and removes it from the open list. Recent items shows one row for each checked-off item that is not on the list. Restoring it, adding it, or finding it already on the list clears that log. Quick add reuses one variant, matched on name, category, store, and tags. An item already on the open list is scrolled into view. A checked match is reactivated in place. A name that does not match creates one record. `decideItemReuse` is that decision.

`ReorderableListView.onReorderItem` passes the insert index after the dragged row is removed. `lib/engine/reorder_engine.dart` is the only place that interprets that index for items and for type-scoped list order.

## Shopping trip

`ListProvider` owns the open list: items, order, selection, and edit. `ShoppingProvider` owns one trip. Checking, hiding, or deleting during a trip writes back to the item's origin list. The open list refreshes only when that origin is the list on screen. Selection and the edit sheet stay on `ListProvider`, so both screens share one selection. Both sides change a list's active-item total through `ActiveItemCount`.

Aisle order is per store. `SettingsProvider.aislePathFor` resolves it. A store without a custom route uses the type's category order. Items inside an aisle are alphabetical. `ShoppingModeEngine.withLearnedStore` records a named store when an item is checked off there. "Any" is not stored as a learned location.

## Lists tab

`ListsTabDestination` decides the Lists tap. On the Lists tab it flips between the open list and `ListSelectionScreen`. `ListPickerSlide` moves the open list off to the right while the selection page enters from the left. The list title's left chevron opens that same slide. From Shop or Profile the tap opens the last list without the slide. A card calls `MacroListProvider.setActiveList` and closes the page with the reverse slide. `AppBackButton` is the left chevron on every back control. The Everything card has no tap. A card shows the active count, the total of items still on the list, and the last change to the list itself. Item adds and check-offs move the counts and leave that time alone. The root scaffold has no drawer. Each category and store header toggles compact view. An up arrow is the standard list and a down arrow is the compact list. The title row no longer carries that icon. Each list card can open the existing share sheet. Color, gradients, and shadows live on `AppColors` and `AppSurfaces`. List cards carry a colored mark. The bottom bar is a floating capsule. Sheets share `AppSurfaces.sheet`. App bars sit on the paper background. Organize Lists uses the same floating card and colored mark as the Lists page. A type's own lists stay a continuous reorderable sheet and use the same colored mark. List rows keep their current height.

## Collaboration

Lists live in `/lists/{listId}` with an `editors` array and `ownerId`. Items live in `/lists/{listId}/items/{itemId}`. Invitations live under `/users/{uid}/invitations`. Group definitions and store aisle paths are device-local in `SharedPreferences`.

Shopping categorization assets are not in the app binary. `scripts/taxonomy/build_dictionary.dart` maps USDA SR Legacy plus the Shopify and Google product taxonomies onto 22 aisles and writes `scripts/taxonomy/out/item_dictionary_v1.json.gz`. That gzip and the raw downloads are gitignored. The hosted copy belongs at `app_assets/categorization/item_dictionary_v1.json.gz`, and the version record belongs at `app_config/categorization_manifest`. After sign-in, including a guest, `DictionaryService` reads that manifest and downloads the gzip only when the local hash is older. A miss or a missing download uses the shopper's default aisle, which starts as `Everything Else`. The engine runs only for `sys_shopping`. `dictionaryKey` is the shared singular lookup key for the dictionary, for `/users/{uid}/category_overrides/{key}`, and for `global_item_categories`. A shopping miss calls `categorizeShoppingItem` after the item is saved. The callable is not deployed until the Gemini secret is set. The client applies the result only when that item is still the same miss.

## Scroll math

Row heights used by the list are constants in `AppConstants`. The name band is the space above the name, the name row, and `titleBadgeGap` before the shop or category pill. A store of Any omits that pill, and the name and circle then use equal padding above and below. `StickyHeaderEngine` uses the same height. Checking an item off turns the row green immediately. The rows then collapse one at a time, and the scroll cache uses that shrinking height. The item moves to completed when its collapse finishes. `ItemLayoutEngine` measures title and tag rows for both the list and Shop Mode, and `ListItemCard` paints badges from the same constants. The measured title width is the row after the circular checkbox slot and the gap beside it. Pill and tag icons start on the first letter of the item name. Their measured width is the row from that letter to the right padding. Compact view eases `pillReveal` from 1 to 0. The card and the scroll cache both use that value, so the pills close with the list height. A known grocery store keeps the light grey pill, and the text uses the chain's main color. A section whose title is that store uses the main color for the title. The shopping list offers those chains beside the stores already on the list. `StickyHeaderEngine` binary-searches a precomputed Y cache. A layout height change must be copied into that cache in the same change. The open list, the completed list, and a shop trip paint aisle headings with `SectionHeader`: caption size, primary blue, uppercase, and the left inset on `AppConstants.sectionHeaderHorizontalPadding`. The band height is `AppConstants.headerHeight`.
