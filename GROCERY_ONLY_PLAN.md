# Grocery and shopping only

Plan only. No code is removed in this step. No list is deleted yet. This file stays uncommitted until Rekha approves the commit and the build.

## Commit check

`git status` on `main` at `c35c4b4`:

- Nothing was staged, and there was no product work waiting to commit.
- Left unstaged on purpose: `analysis_options.yaml` (analyzer excludes for generated and platform folders) and untracked `android/gradle/gradle-daemon-jvm.properties` (Gradle daemon JVM toolchain file).
- HEAD is `c35c4b4 fix: separate and tighten the quick add suggestion card`. Local `main` is 35 commits ahead of `origin/main`.

## Decisions

Rekha answered the questions that change the plan:

1. Delete non-shopping lists. Do not hide them.
2. Keep Shopping, All Shopping, Stores, and Categories.
3. Remove Restaurants now.
4. Organize lists opens stores and aisles directly.
5. No special case for someone else's shared non-shopping list. New lists and shares stay on the existing owner and editor rules if that keeps the build cleaner. This app does not open another person's non-shopping list.

## Product shape

Listicle becomes a grocery and shopping app. A person keeps shopping lists, combines them in All Shopping, shops one store in Shop Mode, and organizes stores and aisles. Sharing stays on a shopping list. Settings stay on Profile.

Movies & TV, Tasks & Todos, Restaurants, Entertainment, custom types, their combined views, and the type picker come out of the product. The polymorphic "any list type" product is retired. Shopping's two axes stay: Stores and Categories.

## What stays

- Shopping lists: open list, quick add, edit, check-off, recent items, batch, reorder, compact view, sort.
- All Shopping, when there is more than one shopping list. Shop this on that view.
- Stores, grocery chain catalog, the unknown-shop offer, aisle dictionary, learned store on check-off.
- Shop Mode on the Shop tab, including the per-store aisle route.
- Profile settings that already exist: account, appearance, text scale, haptics, organize lists, default sort, recent items, compact layout, quick-add defaults, sync status, sign-in.
- Sharing a shopping list, including invitations already in the app.
- Tabs: Lists, Shop, Profile.
- Scroll math, layout constants, and the shopping parser. Those stay shopping-specific.

## What is deleted or renamed

Deleted from the product:

- System types `sys_tasks`, `sys_movies`, `sys_restaurants`, `sys_entertainment`.
- Custom types, New Custom Type, Custom Type, and the cascading delete of a custom type.
- The List Type dropdown on New List.
- Combined views other than All Shopping, including All Movies & TV.
- Type sections on the Lists page. Cards are shopping lists, plus All Shopping when there are two or more.
- Organize Lists as a list of types. Profile currently labels that row Organize List Categories, with trailing text Custom Types.
- Default sort and Quick add as per-type pickers. Each becomes the one shopping choice.
- Dead `lib/models/list_type.dart` (Shopping / Tasks / Movies enum, unused by other Dart files).
- Non-shopping lists this account owns, and their items. This is a build step, not this planning step.

Renamed:

- Profile row Organize List Categories / Custom Types becomes Organize lists, and it opens stores and categories.
- Docs that describe a polymorphic engine: `README.md`, `ARCHITECTURE.md`, `DEVELOPER_HANDOFF.md`, `PRODUCT_REQUIREMENTS.md`, `DEVELOPMENT_PLAN.md`, `CHANGELOG.md`. `FIRESTORE_DB_SCHEMA.md` still stores `typeId`; new lists are `sys_shopping`.

Kept in code until a later slice, even after the UI is shopping-only: `AppListType` as the shopping type, `typeId` on a list, and axis labels from that type. That keeps the handoff rule that UI labels come from the type.

## Slices

Do one slice, verify, then the next. Start only after Rekha approves the commit of this plan and the build. Do not delete lists or remove code until that approval.

### Slice 0. Product contract

Update `PRODUCT_REQUIREMENTS.md` and `DEVELOPMENT_PLAN.md`. Combined view becomes All Shopping only. Settings and organize-lists text drop other types. Names stay Shopping, All Shopping, Stores, and Categories. Do not delete Dart yet. Commit this doc slice with the plan only if she asks.

### Slice 1. Lists page is shopping lists

`ListSelectionScreen` shows shopping lists only. All Shopping stays the first card when there are two or more shopping lists. Other types and their combined cards are not shown. First launch still creates Groceries when the account has no shopping list. If the saved open list is not shopping, open a shopping list or All Shopping. Do not add a path that opens someone else's non-shopping list.

Tests: selection and combined helpers for shopping counts, All Shopping, and Shop this. Widget test that Movies & TV, Restaurants, and a custom type do not appear.

### Slice 2. New List has no type picker

`CreateListScreen` asks only for a name and saves `sys_shopping`. Remove the type dropdown, New Custom Type, and the custom-type sheet from create. First-launch create uses the same screen.

### Slice 3. Organize stores and categories

Profile's organize row opens `TypeDetailScreen` for shopping: Lists, Stores, Categories, and the store aisle route. Remove the type hub, custom-type create, and custom-type delete from `SettingsScreen`. Default sort and Quick add edit shopping only, without a type list.

### Slice 4. Combined view is All Shopping

`CombinedListScreen`, `CombinedListProvider`, and recent items keep the shopping combined path. Drop branches that exist only for another type. `showsShopThis` can stay true for the shopping combined view. Tests that expect All Movies & TV or `sys_movies` change to shopping cases.

### Slice 5. Stop creating or loading other types

`AppListType.systemDefaults` is shopping only. `SettingsProvider` stops loading custom types and stops seeding groups for retired types. Device keys for retired types can stay unread. New lists cannot be created as another type. A new share is a shopping-list share, using the invitation that already exists.

### Slice 6. Delete non-shopping lists

This is the data slice. Hide is not used.

- Delete every non-shopping list this account owns, including Tasks & Todos, Movies & TV, Restaurants, Entertainment, and custom types. Delete the items with the list. Reuse the existing owner delete: `MacroListProvider.deleteList` and `firestore.rules`, which allow delete only when `ownerId` is the signed-in user.
- Then drop retired type settings, custom types, and their group maps from the device.
- A non-shopping list this account does not own stays in Firestore, because only the owner can delete it. This app does not open it, does not show it, and does not add a keep-open path for the other person. The existing editor rules stay as they are. Leaving that document for its owner is the cleaner build, not a special open case.
- After owned non-shopping lists are gone, if the account has no shopping list, create Groceries the way first launch already does.

Tests: a non-shopping list this account owns is deleted with its items; a shopping list is left; a non-shopping list this account only edits is not opened and is not deleted by this account.

### Slice 7. Retire leftover type machinery

After slices 1 through 6, remove unused custom-type APIs, the unused `ListType` enum, and comments that treat the app as a generic taxonomy engine. Keep `AppListType.shopping` and `shoppingTypeId`. Update tests, `ARCHITECTURE.md`, `DEVELOPER_HANDOFF.md`, `BUG_TRACKER.md` if a defect is closed, and `CHANGELOG.md`.

Manual check on a phone: create a shopping list with no type choice, open All Shopping, start Shop this, open stores and categories from Organize lists, share a shopping list. Confirm a former Movies & TV list this account owned is gone.

## Later, not this build

These sit beside shopping lists. They are not new list types.

**Pantry.** A home inventory of what is already in the house, grouped the same way as categories if that still fits. The shopping list stays the trip. Adding "need milk" can skip an item the pantry already has, or still add it if she wants a restock. Checking an item off in Shop Mode can offer to put it in the pantry. Pantry is its own tab or a page from Lists, not a combined shopping view.

**Recipe book.** Saved recipes with ingredients and amounts. A recipe can add missing ingredients to a chosen shopping list. It does not become a list type, and it does not use stores as its main grouping.

**Meal planner.** A week of meals, each meal pointing at a recipe or a simple note. From a day or a week, send what is still missing to the shopping list, after the pantry is checked. The planner does not replace All Shopping or Shop Mode.

Suggested later order: pantry first, because shopping already knows the item and the category; recipe book next, because a recipe is a list of those items; meal planner last, because it needs recipes and the pantry to know what to buy.

Navigation later can add Pantry, Recipes, or Plan without bringing back the type picker.

## Out of scope for this plan's build

Pantry, recipes, meal planner, list search, suggested new categories, sharing finish, voice, watches, web, Mac, foldables. Those stay on the existing plan after the shopping-only shape ships.
