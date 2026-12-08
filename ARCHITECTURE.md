# Listicle architecture

Listicle is a Flutter app for shared lists. Shopping lists can be merged into one store trip. This document is the design spec. Implementation lives under `lib/`. Agent constraints live in `DEVELOPER_HANDOFF.md`. The Firestore shape lives in `FIRESTORE_DB_SCHEMA.md`.

## Layers

| Directory | Responsibility |
| --- | --- |
| `lib/models/` | `ListItem`, `MacroList`, `AppListType`, `GroupConfig` |
| `lib/engine/` | Sort, reorder, aisle path, shopping aggregation, sticky-header math |
| `lib/services/` | Auth, dictionary, migration |
| `lib/providers/` | `ListProvider`, `MacroListProvider`, `SettingsProvider`, `ThemeProvider` |
| `lib/screens/` and `lib/widgets/` | Rendering and gestures |
| `lib/theme/` | `AppConstants` geometry and `AppTheme` styling |

Widgets receive data through constructor parameters. They do not read providers when the caller can pass the value. Screens and providers own navigation and writes.

## List model

A `MacroList` has a `typeId`. Each `AppListType` has two axes. For shopping those labels are Stores and Categories. Items store the axis values on `type` and `category`.

Item position uses three fractional ranks: `categoryOrder`, `typeOrder`, and `globalCustomOrder`. Section order for the open list comes from `SettingsProvider` group lists. List order is `MacroList.displayOrder`.

`ReorderableListView.onReorderItem` passes the insert index after the dragged row is removed. `lib/engine/reorder_engine.dart` is the only place that interprets that index for items and for type-scoped list order.

## Shopping trip

`ListProvider.initializeShoppingMode` loads active items from every `sys_shopping` list. `ShoppingModeEngine` splits them for the chosen store into the main aisle list, items also available at that store, and items hidden from that store. Checking an item writes back to the list it came from.

Aisle order is per store. `SettingsProvider.aislePathFor` resolves it. A store without a custom route uses the type's category order. Items inside an aisle are alphabetical.

## Collaboration

Lists live in `/lists/{listId}` with an `editors` array and `ownerId`. Items live in `/lists/{listId}/items/{itemId}`. Invitations live under `/users/{uid}/invitations`. Group definitions and store aisle paths are device-local in `SharedPreferences`.

## Scroll math

Row heights used by the list are constants in `AppConstants`. `StickyHeaderEngine` binary-searches a precomputed Y cache. A layout height change must be copied into that cache in the same change.
