# Development plan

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
- Screen titles are 18 points.
- An item whose store is Any does not show that pill. The scroll cache omits the same row, and the name sits in the middle of that shorter row.
- Pills start at the circle, and the pill icon is centered on that circle. Tag wrap uses that wider line, and the scroll cache uses the resulting row count.
- A check-off shows a green check and tint immediately, then collapses. Queued check-offs collapse one at a time, and the scroll cache follows the shrinking row.
- The circle tap target is 15% larger than the icon. The icon size and the row layout stay the same.
- The edit sheet shows store and category as one scrolling pill row. The header opens a page to pick or add one, and the current choice is highlighted.
- A reverse swipe closes the row once more than a fifth of the open color is showing. On the delete side, the blue and red count together, and 15% of that strip closes even after the finger crosses onto the green side.
- The Lists tab toggles a selection page. On a list, the first tap opens it and the next tap returns. Coming from Shop or Profile opens the last list. Cards are grouped by type and show the name, the active count, the total, who the list is shared with, and the last change to the list itself. New List and the temporary Settings entry are on the page. The Everything card does nothing. The side drawer is gone. The list screen's leading icon toggles compact view. Each list card opens the existing share sheet.
- The first visual pass is a cool paper canvas, white floating cards with a colored mark, a floating capsule bar, a shadowed title plate, and a soft blue add button. List row heights and the three tab actions are unchanged.
- Sheets, the edit panel, profile groups, and the sign-in button share that white surface and soft shadow. App bars sit on the paper background. Organize Lists uses the same floating cards.
- Category and store headers use the item name size. Compact view is an up or down arrow on the right of those headers, on the same line as the header text. The title row no longer has that icon, and the header band height is unchanged.
- Store and tag icons start on the first letter of the item name. The scroll cache uses the narrower tag line.
- Shopping lists offer a catalog of grocery chains. A matching pill is light grey with the chain's main color as the text. A section titled with that store uses the main color.
- Compact view eases the pills and the list height together.
- The Lists tab slides the open list off to the right and the selection page in from the left. The list title has a left chevron for that page, and every back control uses the same chevron.
- Shopping dictionary Batch 1 maps USDA SR Legacy plus Shopify and Google taxonomies onto 22 aisles. The gzip is built by `scripts/taxonomy/build_dictionary.dart`. Version 2 is hosted at `app_assets/categorization/item_dictionary_v2.json.gz`, and version 1 remains in the bucket. Firestore and Storage rules are deployed to `listicle-36491`.
- Shopping lists categorize from a shared singular key, a per-user override, and the versioned dictionary. Gibberish and a miss use the shopper's default aisle. The manifest is published.
- Shopping quick add reads the open list, Tier 1 overrides, and the synced dictionary. A typed amount or store is kept when a suggestion is chosen. Other list types suggest only their own items.
- The store and category picker is a searchable list. Add appears when the typed name is new. The current choice stays first and highlighted.
- The shopping miss callable `categorizeShoppingItem` is implemented and unit-tested. It is not deployed. It needs the `GEMINI_API_KEY` secret first.

## Active

- Search on a list is still a stub in `lib/widgets/main_options_sheet.dart`. Recent items opens from that sheet.

## Upcoming

- Continue the premium look on list rows and the remaining settings screens. Keep it minimal: soft depth, no extra chrome, and no change to scroll height.
- Build the Everything list. It gathers shopping items from every list. The card on the selection page is only a placeholder until then.
- Finish the main settings page. The temporary Settings entry on the list selection page can leave once that page is the real home for those controls.
- Deploy `categorizeShoppingItem` after `GEMINI_API_KEY` is stored in Secret Manager. The function is Gen 2, `nodejs24`, region `us-central1`.
- Confirm drag, section order, and store routes on a device. Unit tests pass. The gesture has not been exercised on a phone in this session.
- Decide whether group order and aisle paths should sync through Firestore so collaborators share one route.
- Keep `DEVELOPER_HANDOFF.md` aligned when an agent-facing rule changes.

## Working agreement

One cohesive slice at a time. Update the matching doc and `CHANGELOG.md` in that slice. Run `flutter test` and `flutter analyze` before committing code.
