# Changelog

## Unreleased

### Added

- A shared list sends a phone alert when someone else adds an item, removes an item, or checks an item off. An invitation sends an alert too. Your own changes do not alert you. Profile Notifications asks for permission. Tapping an alert opens that list. An invitation alert opens Profile when that list is not joined yet. The open list still updates live through the existing sync.

### Changed

- The Lists page shows each list name with the active and total counts on the right, and a menu for share, stop sharing, share as text, rename, and delete or leave. The cards sit close together. New List and All Items are two equal pills under the cards. All Items opens All Shopping and appears when there is more than one shopping list.
- The list menu can share the open list as readable text. Profile Export Data shares one list or every list as a text file or a CSV. An email with no Listicle account shares that same text copy. The placeholder join link is not sent. The view link waits until that page exists.
- All Shopping no longer keeps the previous list's item listener. Opening a list listens to that list again. An edit opened from All Shopping keeps the edited list's listener until the sheet closes.
- Opening a list no longer reads every item of every list. A list with no stored count gets that count from the list that is open. Other-list titles for the edit sheet are read when quick add or the edit sheet opens. All Shopping uses the items it already holds.
- An item add, check-off, delete, or restore writes the item and the list counts in one batch.


- The edit sheet slides up when it opens and back down when it closes. Quick add, the store and category search title, and the batch title ease in. Bottom sheets and dialogs use the same 320 ms motion as a page slide.
- The arrow on a store or category header collapses or expands only that section's item cards. Profile Compact List Layout and the list options switch still compact the whole list.

### Fixed

- Accepting a shopping invitation adds the person to the list. The green check used to read the list first, and that read is denied until the person is already an editor, so the tap did nothing and the invitation stayed.
- The first tap on a store or category arrow now eases that section between compact and expanded. The section used to jump straight to the new height.
- Tapping a store or category arrow no longer starts the other sections moving before only that section settles.
- Profile List settings can choose the Lists transition: Slide, Slide up, Slide down, Flip, Zoom in, Zoom out, or From card. From card grows the tapped list card into the full list page and shrinks that page back into the card. The choice is saved and applies only between the open list and the Lists page. Slide stays the default.
- The bottom bar has Recipes and Meal Planner placeholders. Those pages say they are coming soon. Tabs are Lists, Recipes, Meal Planner, and Profile.
- Shop Mode is off the current app. The Shop Mode tab and Shop this on All Shopping are gone. Tabs are Lists and Profile. All Shopping is the shopping view. The trip screens, provider, engine, and tiles stay in the repository for a later rebuild. Shopping lists are not deleted.
- Leftover type machinery is gone. Custom-type create and delete, the unused ListType enum, the unused type-wide list purge, and retired system types other than shopping are removed. Shopping stays, with its Stores and Categories labels. Shopping lists are not deleted by this cleanup.
- Owned non-shopping lists are deleted with their items through the existing owner delete. A list this account does not own stays and is not opened. After those deletes, retired type settings leave the device. An account with no shopping list then gets Groceries.
- Shopping is the only system type. Custom types are not loaded, retired types are not given new groups, and a new list cannot be saved as another type. A new share is a shopping-list share on the existing invitation. Other-type lists are not deleted in this slice.
- The combined view is All Shopping. It reads shopping lists, uses the shopping dictionary and store offer, and can start Shop this. Branches that served another type's combined view are gone from that path. Other-type lists are not deleted in this slice.
- Organize lists opens shopping Lists, Stores, and Categories, including the store aisle route. The type hub, Custom Type, and custom-type delete are gone from that path. Default sort and Quick add edit shopping only, without a type list. Other-type lists are not deleted in this slice.
- New List asks only for a name and saves a shopping list. The type picker and New Custom Type are gone from that screen. First launch uses the same form. Other-type lists are not deleted in this slice.
- The Lists page shows shopping lists. All Shopping is the first card when there are two or more shopping lists. Movies & TV, Restaurants, custom types, and their combined cards are not shown. A saved list that is not shopping opens a shopping list. An account with no shopping list still gets Groceries. Other-type lists are not deleted in this slice.
- The product contract is grocery and shopping only. `PRODUCT_REQUIREMENTS.md` and `DEVELOPMENT_PLAN.md` keep the names Shopping, All Shopping, Stores, and Categories. Combined view is All Shopping. Organize lists opens stores and categories. Movies & TV, Tasks & Todos, Restaurants, Entertainment, custom types, their combined views, and the type picker leave in later slices of `GROCERY_ONLY_PLAN.md`. No list is deleted in this docs slice.

### Added

- After a shopping item is added, a place named with `from` or `at` can become a store. The toast says the item was added and offers that place for 10 seconds. A downward swipe dismisses it. Yes opens a dialog with the name in an outlined field, and Save creates the store and moves the phrase onto that item. Phrases such as `from scratch`, `from the back`, and `from California` stay as they are.
- The store page titles its plate Search or Add Stores, and the category page titles it Search or Add Categories. Tapping the title turns that plate into the search field, the way a list title turns into quick add.
- The edit sheet outlines each text field, lines Cancel up with the item name and the section titles, and uses the row-title size for Stores, Categories, and Tags. Suggestion chips in the short sheet sit above the gesture bar. Each row shows at most five choices and then View all. The current choice stays first, and clearing it leaves that pill in place. Words in the name fill the row, then this account's check-offs of that item, then the choices this person uses most. Tapping a tag's words renames it on this item.
- Every text role is one size larger. Screen titles are 20, row titles 18, body text 16, and captions 14. A wrapped item name uses that taller line.
- Sync on Profile shows whether the last list save succeeded. A save that is still sending says Saving. One that landed says Saved. One that did not says Not saved. The row follows the writes lists already send.
- Quick add uses a saved unit and list when the typed name leaves them out. Shopping starts at pieces and the last shopping list. A unit written in the name, such as pounds, is kept. Profile sets both, on this device.
- Each list type has a starting sort. Default sort on Profile sets it. A new list copies that sort, and changing the default later leaves lists that already exist as they are. Changing sort on an open list saves only that list, on this device. A list that has never chosen a sort stays grouped by its second axis, such as Categories on a shopping list.
- Profile can unlink Google when another sign-in still opens that account. Google stays linked when it is the only way in. Delete account removes private lists and that person's settings. A list they own that other people use has to be passed to an editor, or deleted, first. Lists they only edit stay with those people.
- Profile is the settings page, and the Lists gear opens it. Appearance is light, dark, or match the phone. Text scale lives on that page. The separate settings page is gone. Haptics is remembered, and a long press on a row follows it. Notifications says alerts arrive with sharing.
- All Shopping can start a trip with Shop this. That opens the same store trip as the Shop tab. Another type's combined view does not show it.
- All Shopping, and the same view for every other type, checks an item off with the same collapse as a single list. View Recent Items shows the recent items from those lists, newest first, with each item's list on the row. Putting one back, or removing it from recent, saves on that list.
- All Shopping, and the same view for every other type, can add an item. The item goes to the list of that type this person last added to, and they can pick another list before it saves. The new row shows that list. A row swipes like a list row: right to check off, left to edit or delete. Edit and delete save on the item's own list.
- Each list type with more than one list starts with a combined card, named All plus the type, such as All Shopping or All Movies & TV. A section with one list does not show it. Opening it shows the active items from those lists, grouped like one list. The list an item belongs to is a pill beside the store or category pill. Checking an item off saves it on that list.
- Every page change slides the way the open list and the Lists page do. A deeper page comes in from the right, a store or category choice comes up from the bottom, the app rises from sign-in, and sign-out drops the sign-in page in from the top. The Lists, Shop, and Profile tabs slide toward the tab that was tapped. Every page title sits in the same rectangular plate as the open list name.
- Screen titles are centered, including the open list name, and they share one size and weight. Settings and form group labels use the same blue caption as an aisle heading. Store, category, and trip-store choices use the same floating card as a list on the Lists page.
- Shopping dictionary build in `scripts/taxonomy/`. It maps USDA SR Legacy and the Shopify and Google taxonomies onto 22 aisles and writes a gitignored gzip. The hosted dictionary is version 2 at `app_assets/categorization/item_dictionary_v2.json.gz`. Version 1 stays in the bucket. Firestore and Storage rules cover `app_config/categorization_manifest`, `app_assets/categorization/`, and per-user category overrides.
- A measurement in the middle of a shopping name is kept as a tag. `Pod Juice 35 mg Strawberry Icecream Salt Nic 5 Packs` is quantity 5, unit `pk`, with a `35 mg` tag. A single dictionary word chooses the aisle only when every dictionary word agrees, so `salt` no longer files that name under Condiments & Spices. Names whose words point at different aisles, such as `kale chips` or `Chips and Salsa`, wait for the cloud.
- A second measurement on a shopping name is kept as a tag. `Naked Watermelon Ice Salt Nic 25 mg 3 pack` is quantity 3, unit `pk`, with a `25 mg` tag.
- When a new shopping item leaves Everything Else for its aisle, the list scrolls to that row and the row flashes again under the new header.
- A spelled grocery unit stays the unit. `100 grams of Kesar` is `Kesar` with quantity 100 and unit `grams`. `of` after a unit is not part of the title, and a bare count such as `100 Kesar` stays `pcs`.
- Store and category search keeps a close spelling, such as Kroger for KRI or Krogers. The typed name is the first row, with Add on the right. The keyboard Done key only dismisses the keyboard.
- The store and category page is a tappable list. Search narrows it, and Add appears when the typed name is not already there.
- Shopping quick add suggests from the open list, the shopper's aisle overrides, and the synced dictionary. A leading amount or store stays on the item when a suggestion is chosen, and short names come before long taxonomy phrases. Dictionary titles are shown in title case.
- Shopping lists parse quantity, unit, store, and tags from the item name, then categorize from the user's overrides and the downloaded dictionary. A configured store matches anywhere in the name, including a different apostrophe. Names that are also grocery words, and phrases already in the dictionary, stay in the title unless the store has `from`, `at`, or `only`. `Giant` needs one of those cues even when it is not in the dictionary. Fractions count as quantities, and a pack count such as `2 12-pack` keeps the pack size in the title. Frozen, canned, dried, and pet words choose the aisle before a single food word does. The default aisle is chosen in the shopping type settings. Quantity can be a decimal.
- A shopping miss can ask the `categorizeShoppingItem` callable for an aisle. The function and its Gemini secret are local until they are deployed. The item keeps its fallback aisle if the call is unavailable or the item changed.
- `.cursorrules` and an always-on Cursor rule for root-cause diagnosis, layer boundaries, batch scope, tests, living docs, and Conventional Commits.
- Baseline specs: `ARCHITECTURE.md`, `DEVELOPMENT_PLAN.md`, `BUG_TRACKER.md`, and this changelog.

### Removed

- The bundled USDA JSON, the Profile "UPLOAD GLOBAL DICTIONARY" button, and the unused `google_generative_ai` dependency.

### Fixed

- The quick add suggestion card is tinted and outlined so it does not blend into the list. Each suggestion is a shorter row and still shows the name, category, and store at the same sizes.
- Typing in the add field no longer paints an overflow warning. A long category or store on a suggestion shrinks instead of running past the card.
- The keyboard Done key closes the keyboard after a quick add, so the store toast is not covered.
- The store confirmation shows the name in an outlined field, the same hairline as the edit sheet, so the name can be edited before Save.
- A grocery chain from the store catalog is saved as the store. `2% Milk from Aldi` is `2% Milk` at Aldi, including when that list has not saved Aldi yet. A chain the list already saved keeps that list's spelling.
- Swiping the edit sheet down no longer writes the draft. When something changed, a toast says Changes not saved and Save writes that draft. Done still saves immediately.
- The phone status bar keeps dark icons on the light paper and light icons on the dark paper, including pages whose title bar is transparent.
- A cloud tag that repeats the product name is dropped. `Pod Juice Berry Blast Salt Nic` keeps `Salt Nic` in the name, and `55 mg` stays the tag.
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
- Store and category on the edit sheet are one scrolling row of pills. The selected pill is blue and starts the row. Choosing another pill in the row highlights it without moving the row. The header opens a searchable list for that choice.
- Reversing a swipe after more than a fifth of that side's color is showing closes the row. The close peeks at about 15% of the other color, then snaps shut. On the delete side, edit and delete count as one strip, and 15% of that strip closes even if the finger has crossed onto the green side.
- Tapping the list title opens a full-width add field. The title and the field share a shorter height and barely rounded corners. Barcode and voice icons sit at the field's right edge as placeholders. The back button and the check button are gone.
- The list title sits centered between the menu and the overflow icon, and the box is a little wider. The add hint starts at the left of the field.
- The Lists tab opens a page of list cards. Tap it again to return to the last list. Each card shows the name, the active count, the total, who the list is shared with, and the last change to the list itself. New List and Settings are on that page. The Everything card does nothing yet.
- The side drawer is gone. The list screen's leading icon toggles compact view.
- Each list on the selection page has a share button. It opens the same share sheet as the list menu.
- The canvas is a cool paper gradient. List cards, the title plate, the bottom bar, and the add button carry a quiet shadow. The add button uses a light blue gradient.
- The Lists page uses a colored circle in front of each name, and the bottom bar floats as a rounded capsule. The open list, its row heights, and the three tab actions are unchanged.
- Sheets, the edit panel, profile groups, and the sign-in button use the same white surface, round corner, and soft shadow. App bars sit on the paper background. Profile content clears the floating bar.
- Organize Lists uses the same floating cards and colored marks as the Lists page. The Custom Type button uses the soft blue gradient.
- A type's lists keep their drag order. Each name has the colored mark, and the add button matches the main list.
- Category and store headers use the item name size. The compact control sits on the right of those headers as an up arrow for the standard list and a down arrow for the compact list. It is no longer on the title row. The header band height is unchanged. The arrow shares the header text's line.
- Store and tag icons start on the first letter of the item name. Tag wrap uses that narrower line, and the scroll cache follows it.
- Shopping lists include a catalog of grocery chains. A chain's pill is light grey, and the text uses the chain's main color. A section titled with that store uses the main color.
- Compact view eases the pills shut and open. The list height follows that same ease.
- The Lists tab slides the open list off to the right and brings the selection page in from the left. A left chevron on the list title opens that page. Every back control uses that same chevron.
