# Development plan

The product contract for the combined list, settings, sharing, Shop Mode, voice, and later devices is `PRODUCT_REQUIREMENTS.md`. The shopping-only build order is `GROCERY_ONLY_PLAN.md`. This file is the milestone list.

## Completed

- Polymorphic list types with two axes, alias labels, and custom types.
- Shared Firestore lists, invitations, and owner versus editor deletion.
- Quick add, dictionary suggestions, batch select, and fluid edit.
- Shopping mode that merges active shopping lists for one store, including learned locations and hide.
- Engineering rules and baseline docs (`.cursorrules`, this file, `ARCHITECTURE.md`, `BUG_TRACKER.md`, `CHANGELOG.md`).

- List and Shop Mode measure title and tag rows through `ItemLayoutEngine`, using `AppConstants` and `FluidGeometry`.
- A shopping trip lives in `ShoppingProvider`. The open list refreshes only when a trip edit belongs to that list.
- Quick add and the edit sheet suggest a misspelled name through `SuggestionRanker`.
- A checked item stays one record. Recent items shows it until it is back on the list. Quick add puts that same record back and drops it from Recent.
- Screen titles, row names, sentences, and captions share one size and weight from `AppTheme`, in light and dark.
- List section headings use the same blue caption style and left inset as a shop aisle heading.
- An item name sits closer to its store or category pill. The scroll cache uses that shorter name band.
- Every text role is one size larger: screen title 20, row title 18, body 16, caption 14. A wrapped item name uses that taller line.
- Store and category pages use Search or Add plus the axis name as the title. Tapping it turns that plate into the search field.
- Shopping quick add treats a grocery catalog chain as the store. `2% Milk from Aldi` saves `2% Milk` at Aldi even when Aldi is not yet one of the list's stores.
- Quick add suggestions sit on a tinted, outlined card so they do not blend into the list. The rows are shorter than a list row and still show the name, category, and store at the same sizes.
- Quick add suggestions keep a long category and store inside the card. The pills shrink instead of painting an overflow warning while the name is typed.
- An unknown shop in a shopping name, such as `from Prabhu Groceries`, asks with a 10-second toast. Yes opens a dialog with the name in an outlined field, then saves that store on the item. `from scratch` and other common phrases do not ask.
- Swiping the edit sheet down leaves the item unchanged. A toast offers Save when the draft changed. Done still writes immediately.
- The edit sheet outlines text fields and aligns Cancel with the name and the section titles. Store and category rows show five choices plus View all. Words in the name, then this account's check-offs, choose those five. A tag can be renamed on the item.
- An item whose store is Any does not show that pill. The scroll cache omits the same row, and the name sits in the middle of that shorter row.
- Pills start at the circle, and the pill icon is centered on that circle. Tag wrap uses that wider line, and the scroll cache uses the resulting row count.
- A check-off shows a green check and tint immediately, then collapses. Queued check-offs collapse one at a time, and the scroll cache follows the shrinking row.
- The circle tap target is 15% larger than the icon. The icon size and the row layout stay the same.
- The edit sheet shows store and category as one scrolling pill row. The header opens a page to pick or add one, and the current choice is highlighted.
- A reverse swipe closes the row once more than a fifth of the open color is showing. On the delete side, the blue and red count together, and 15% of that strip closes even after the finger crosses onto the green side.
- The Lists tab toggles a selection page. On a list, the first tap opens it and the next tap returns. Coming from Shop or Profile opens the last list. Cards are grouped by type and show the name, the active count, the total, who the list is shared with, and the last change to the list itself. New List and the temporary Settings entry are on the page. The Everything card does nothing. The side drawer is gone. The list screen's leading icon toggles compact view. Each list card opens the existing share sheet.
- The first visual pass is a cool paper canvas, white floating cards with a colored mark, a floating capsule bar, a shadowed title plate, and a soft blue add button. List row heights and the three tab actions are unchanged.
- Sheets, the edit panel, profile groups, and the sign-in button share that white surface and soft shadow. App bars sit on the paper background. Organize Lists uses the same floating cards.
- Category and store headers use the item name size. Compact view is an up or down arrow on the right of those headers, on the same line as the header text. That arrow collapses or expands only the cards in its own section. Profile and the list options switch still set the whole list. The title row no longer has that icon, and the header band height is unchanged.
- Store and tag icons start on the first letter of the item name. The scroll cache uses the narrower tag line.
- Shopping lists offer a catalog of grocery chains. A matching pill is light grey with the chain's main color as the text. A section titled with that store uses the main color.
- Compact view eases the pills and the list height together.
- The Lists tab slides the open list off to the right and the selection page in from the left. The list title has a left chevron for that page, and every back control uses the same chevron.
- Shopping dictionary Batch 1 maps USDA SR Legacy plus Shopify and Google taxonomies onto 22 aisles. The gzip is built by `scripts/taxonomy/build_dictionary.dart`. Version 2 is hosted at `app_assets/categorization/item_dictionary_v2.json.gz`, and version 1 remains in the bucket. Firestore and Storage rules are deployed to `listicle-36491`.
- Shopping lists categorize from a shared singular key, a per-user override, and the versioned dictionary. Gibberish and a miss use the shopper's default aisle. The manifest is published.
- Shopping quick add reads the open list, Tier 1 overrides, and the synced dictionary. A typed amount or store is kept when a suggestion is chosen. A list that is not shopping suggests only its own items.
- The store and category picker is a searchable list. A close spelling stays in the results. The typed name is the first row, with Add on the right, and the keyboard Done key only dismisses the keyboard.
- A measurement anywhere in a shopping name is parsed. The rightmost count stays the quantity and other measurements are tags. A single dictionary word chooses the aisle only when no other dictionary word disagrees.
- A cloud aisle change scrolls the open list to the item and flashes the row in its new category.
- A cloud tag that repeats the saved title is dropped. Product words stay in the name. A strength such as `55 mg` stays a tag.
- Screen titles are centered and share one size and weight, inside the same rectangular plate as the open list. Status icons follow the paper brightness, including over a transparent title bar. Settings and form group labels use the aisle caption. Store, category, and trip-store choices use the same floating card as the Lists page. List row height is unchanged.
- Page changes slide. A deeper page comes from the right, a choice page comes from the bottom, the app rises after sign-in, and sign-in drops in from the top on sign-out. Tabs slide toward the tapped tab. The edit sheet slides up and down. Quick add, axis search, and the batch title ease in. Bottom sheets and dialogs use the same timing. A section arrow eases that section on the first tap. The list and the Lists page use the Lists transition chosen on Profile. Slide is the default side motion. The other choices are Slide up, Slide down, Flip, Zoom in, Zoom out, and From card. From card grows the list card into the full list page and shrinks that page back into the card.
- Spelled grocery units are parsed with the quantity. `grams` stays `grams`, `of` after a unit is dropped from the title, and a number with no unit stays `pcs`.
- The shopping miss callable `categorizeShoppingItem` is implemented and unit-tested. It is not deployed. It needs the `GEMINI_API_KEY` secret first.
- The selection page puts All Shopping, All Movies & TV, and the same name for every other type under that type's heading when the type has more than one list. One list does not show All. The card opens the active items from those lists. The source list is a pill beside the store or category pill. A check-off collapses like a single list, then the item is recent on its own list. Recent items on that view are the recent items of those lists. Edit, delete, and quick add write back to one list. All Shopping shows Shop this, which opens the same trip as the Shop tab. Another type's combined view does not.
- Profile is the settings page. The Lists gear opens that page. Light, dark, and match the phone are saved, and the text scale lives on that page. The separate Lists settings page is gone. Haptics is saved, and a long press follows it. The app-icon badge switch is gone. Notifications asks for permission and saves the phone for list alerts. Unlink Google removes it when another sign-in still opens the account. Delete account removes private lists and the user record. A list they own that other people use has to be passed on or deleted first. Each type has a starting sort on that page. A new list copies it. An open list can keep its own sort. Quick add has a unit and a destination list for a typed item that leaves them out. Shopping starts at pieces and the last shopping list. A unit written in the name is kept. Sync on Profile shows whether the last list save succeeded. It follows the writes those lists already send.
- All Shopping stops the previous list listener. A missing list count is seeded from the open list. Other-list suggestion titles load when quick add or the edit sheet opens. An item change and its count change write in one batch.
- The list menu shares the open list as readable text. Profile exports one list or every list as text or CSV. A share message for someone without the app is that text copy. The view link is still unbuilt.
- Accepting a shopping invitation adds the person to the list. The check does not read the list before that write. An invitation already on the other phone can be accepted again.
- A shared list alerts the other editors when an item is added, removed, or checked off, and when an invitation arrives. The person who made the change is not alerted. Profile Notifications turns the alerts on.
- The Lists page shows the name and the active and total counts on each card. A menu on the card shares, stops sharing, shares as text, renames, and deletes or leaves. New List and All Items are equal pills under the cards. All Items opens All Shopping.
- Grocery and shopping only, following `GROCERY_ONLY_PLAN.md`. The Lists page shows shopping lists. All Items opens All Shopping when there is more than one list. New List saves a shopping list. Organize lists opens shopping Lists, Stores, and Categories. The combined view is All Shopping. Shopping is the only system type. Owned non-shopping lists are deleted with their items. A list this account does not own stays and is not opened. Leftover custom-type APIs, the unused ListType enum, and comments that treated the app as a generic taxonomy are gone. Shopping lists stay.

## Active

- Search on a list is still a stub in `lib/widgets/main_options_sheet.dart`. Recent items opens from that sheet.

## Upcoming

- After the shopping-only phone app: a pantry of what is already at home, a recipe book, then a meal planner. Those sit beside shopping lists. They are not list types. Recipes and Meal Planner already have placeholder tabs.

- Suggest a new shopping category when none of the 22 aisles fits. This is a plan only. The cloud still has to pick one of the 22 until this is built. Show it when the assignment is a poor fit, and also from the category selection screen. A bottom banner reads New Suggested Category. Tapping it opens a page with the product names, then two tappable category suggestions with one already selected. The shopper can confirm, dismiss, or leave one of those products uncategorized.
- Continue the premium look on the edit sheet and the type-detail rows. Keep it minimal: soft depth, no extra chrome, and no change to scroll height.
- Finish the rest of the settings home. Privacy, terms, and the Flutter license page are still placeholders. The custom theme engine waits until the phone apps are finished.
- Finish sharing from that file: one household per account, edit invites, and a read-only web link for someone without the app. Text and CSV export, the message copy of a list, and phone alerts for a shared list are built. Per-list mute is still later. The placeholder join link is no longer sent. The view link waits until that page exists.
- Shared lists use one group order and one aisle route per store, stored in Firestore. Until that slice ships, both stay on the device.
- Shop Mode is off the current app. Rebuild it later. The parked code lives in `ShoppingProvider`, `ShoppingModeScreen`, `ShoppingModeEngine`, `ShoppingItemTile`, and `ShoppingStorePicker`. Store and aisle management from the list is still specified in `PRODUCT_REQUIREMENTS.md`.
- After the phone app: in-app voice, then watches, then the full web and Mac apps. Phone assistants and home assistants follow. Foldables are last.
- Deploy `categorizeShoppingItem` after `GEMINI_API_KEY` is stored in Secret Manager. The function is Gen 2, `nodejs24`, region `us-central1`.
- Confirm drag, section order, and store routes on a device. Unit tests pass. The gesture has not been exercised on a phone in this session.
- Keep `DEVELOPER_HANDOFF.md` aligned when an agent-facing rule changes.

## Working agreement

One cohesive slice at a time. Update the matching doc and `CHANGELOG.md` in that slice. Run `flutter test` and `flutter analyze` before committing code.
