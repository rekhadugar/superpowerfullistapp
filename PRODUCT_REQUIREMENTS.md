# Product requirements

Decisions for the work that is not already listed in `DEVELOPMENT_PLAN.md`. The plan file stays the milestone list. This file is the contract for what those milestones mean.

The phone app for iOS and Android comes first. Watches, the full web and Mac apps, and foldables wait until that phone app is finished. A small web page for shared links is part of sharing, not the full web app.

## Shopping-only destination

Listicle is a grocery and shopping app. Names stay Shopping, All Shopping, Stores, and Categories. Movies & TV, Tasks & Todos, Restaurants, Entertainment, custom types, their combined views, and the type picker leave the product. The build order is `GROCERY_ONLY_PLAN.md`. Slice 0 is this contract. Later slices change the app. Slice 6 deletes non-shopping lists this account owns, with their items. A non-shopping list this account does not own stays and is not opened. Slice 7 retires leftover custom-type APIs, the unused ListType enum, and comments that treated the app as a generic taxonomy. Shopping lists stay. Shop Mode is off the current app. All Shopping is enough for shopping. The Shop Mode code stays in the repository for a later rebuild.

Pantry, a recipe book, and a meal planner sit beside shopping lists later. They are not list types, and they are not this build.

## Already in the app

- Lists are grouped by type on the selection page. Each card shows the name, the active count, the total, who it is shared with, and the last change to the list itself. The shopping-only destination replaces those type groups with shopping lists and All Shopping.
- An Everything card sits in its own section above the types. It does not open.
- Two people with accounts can share a list. An email that matches a Listicle account writes an invitation. The Profile tab can accept or decline. Accepting adds that person as an editor. Items on a shared list already update live through Firestore.
- If the email has no account, the sheet offers a share message. That message is a readable copy of the list. It does not include a view link.
- Shop Mode builds one trip for one store from active shopping lists.
- Light and dark colors exist. The app follows the phone setting. There is no in-app choice.
- The Profile tab is a settings list. Cloud sync, appearance, notifications, default sort, quick-add defaults, account management, and the legal rows say they are coming soon. Export shares one list or every list as text or CSV. Haptics and the app-icon badge change only until the page is left. Text scale, Google account linking, organize lists, recent items, compact layout, and sign-out work. Text scale lives on the separate Settings page opened from the Lists gear.
- Store and aisle setup lives under Organize Lists, then a type, then that type's groups. A shopping list does not open it directly. The shopping-only destination opens stores and categories from Organize lists, with no type hub.
- The quick-add voice icon does nothing.
- Group order and aisle paths are stored on the device, so two people on one list can see a different route.

## Already planned, and unchanged

- A suggested new aisle when none of the 22 fits, from the banner described in `DEVELOPMENT_PLAN.md`.
- The remaining visual pass on the edit sheet and the type-detail rows.
- Deploying the shopping categorization function after the Gemini secret is stored.
- Search on a list. The menu row is still a stub.
- Checking drag, section order, and store routes on a phone.

## Decisions

1. The combined view is All Shopping, not one pile of every list in the app. Its name is All Shopping. A name that already starts with All is not prefixed again. Other type combined views leave with those types.
2. The combined view is not its own saved list. Each item stays on the list it was added to. Checking it off, editing it, or deleting it writes back to that list.
3. Shop Mode is off the current app. All Shopping answers what is needed across the shopping lists. A later rebuild can bring back a one-store trip.
4. Profile is the only settings home. The gear on the Lists page opens that same page.
5. An account belongs to one household in the first version.
6. A person without the app can open a link and view the list on the web. They can edit after they install Listicle and sign in, and only when the sender invited them to edit.
7. People who share a list use one group order and one aisle route per store. Those move from the device to Firestore with the sharing work. Until that ships, they stay on the device.
8. Light, dark, and match-the-phone are a settings choice in the phone app. A theme engine for custom colors waits until the iOS and Android apps are finished.
9. Voice inside quick add comes before Siri, Gemini, Alexa, or Home Assistant.
10. After the phone app: watches, then the full web and Mac apps. Foldables are last.
11. The page a share link opens is part of sharing. It is not the full web app.

## 1. The combined list

The Lists page shows shopping lists. Each card shows the list name, the active count and the total count on the right, and a menu. That menu can share the list, stop sharing when the owner has other people on it, share the list as text, rename it, or delete it. A person who only edits the list can share it as text or leave it. The cards sit close together. Under the cards, New List and All Items are two equal pills. All Items is shown only when there is more than one shopping list. One shopping list does not show All Items. The lists the user created stay in their current order.

All Items opens All Shopping. The counts on that view are the sums of the shopping lists.

Opening it closes the selection page and shows the items in the same rows as a normal list. The title plate uses All Shopping. The chevron returns to the selection page. The Lists tab still toggles between this view and the selection page.

All Shopping groups the combined items the way one shopping list does, by category. Each row names the list the item belongs to.

Quick add runs the shopping parser. With one shopping list, the item goes there. With more than one, it goes to the shopping list this person last added to, and the row says which list received it. They can change the destination before saving when more than one shopping list exists. Closing quick add without saving leaves the last saved destination in place.

A row swipes like a list row. A right swipe checks it off. A left swipe opens edit and delete. Edit and delete save on the item's own list, and delete can be undone. Tapping the row opens the same edit sheet.

Checking an item off follows the same collapse as a normal list, then the item is recent on its own list. Recent items on the combined view are the recent items of those lists.

The combined view is not shared by itself. Share the underlying lists.

All Shopping does not start Shop Mode.

## 2. List selection

The separate Everything section goes away. The Lists page shows shopping lists. All Items opens All Shopping when there is more than one shopping list. Movies & TV, Tasks & Todos, Restaurants, Entertainment, custom types, and their combined cards are not shown. This app does not open another person's non-shopping list.

Cards, counts, share, and the slide between the selection page and the open list stay as they are. All Shopping is the only combined card. New List asks for a name and saves a shopping list. There is no type picker.

## 3. Settings

Profile is the settings page. The Lists gear pushes that page. Do not keep a second, thinner settings page once the controls below live on Profile.

Build these, in this order:

| Control | Required behavior |
| --- | --- |
| Account | Show the signed-in name, email, and photo. Link or unlink Google. Sign out. Delete the account and its private data. Deleting an account leaves shared lists for the other editors. The owner must pass ownership or delete those lists first. |
| Appearance | Light, dark, or match the phone. This uses the themes that already exist. |
| Text scale | The slider that is on the Lists Settings page today, moved here. |
| Haptics | The switch persists. |
| Notifications | Per-list mute, and a master switch, once push exists. Until then the row explains that alerts arrive with sharing. |
| Organize lists | Stores and categories for shopping. The row opens that page directly. There is no type hub and no custom type. |
| Default sort | The starting sort for a new shopping list. An open list can still change its own sort. |
| Recent items | The page that already exists. |
| Compact layout | The switch that already exists. |
| Quick-add defaults | The unit and the destination shopping list used when a typed item does not say. Shopping starts at pieces and the last shopping list. |
| Sync | Replace the Cloud Sync row. Lists already sync. Show whether the last write succeeded. Do not build a second sync system. |
| Export | Covered in section 7. |
| Legal | A privacy policy, terms, and the Flutter license page. |

The app-icon badge waits for notifications. It does not ship as a switch that does nothing.

## 4. Household and sharing

A household has a name, one owner, and members who each have a Listicle account. The owner invites by email, removes a member, and renames the household. A member can leave. An account is in at most one household.

A shopping list is shared with specific people, with the household, or with both. New shares use the invitation that already exists.

- Sharing with a person uses the invitation that already exists. They become an editor when they accept.
- Sharing with the household adds each current member as an editor. A person who joins the household later is invited to the lists that are shared with the household. A person who leaves, or is removed, loses those lists and keeps any list that was shared with them by name.
- The owner of a list can remove an editor. An editor can leave. The rules already in `FIRESTORE_DB_SCHEMA.md` stay: only the owner deletes the list.

The share sheet lists current editors, pending invitations, and whether the household is included. The email field stays.

Group order and the aisle route for a store are part of the shared shopping list, stored for every editor, not only on one phone.

## 5. Live updates and alerts

Editors already see adds, edits, and check-offs live. That stays the requirement. Do not add a second sync path.

Push alerts, once sharing is on:

- Someone invites you to a list or a household.
- Someone adds, checks off, or deletes an item on a shared list.
- Your own edits do not alert you.
- A muted list sends nothing. The in-app invitation rows on Profile stay.

There are no quiet hours in the first version.

## 6. Someone without the app

Sending to an email that has no account creates an invite token. It does not add an editor.

The message can go through the phone's share sheet, so WhatsApp, Messages, and Mail all work. The link opens a web page that shows the list read-only and offers the store download. The owner can turn that link off. Turning it off breaks the old link.

After the person installs and signs in:

- The same email as the invite accepts editing, and they become an editor.
- A different account can open the view link only. They do not become an editor unless the owner invites that account.

View access and edit access are different. A view link never writes items.

## 7. Export, a link, and a message

From the list menu, and from Export on Profile:

- Share the list as readable text through the phone share sheet. That is the path for WhatsApp, Messages, and Mail. It sends a copy. It does not add an editor.
- Export one list, or all lists, as a file. Text and CSV are both available.
- Copy or share a view link for one list. That is the link in section 6.

The placeholder `listicle.app/join` link is replaced by this token link. It is not shipped as a working URL before the page exists.

## 8. Navigation and Shop Mode

The tabs are Lists, Recipes, Meal Planner, and Profile. Recipes and Meal Planner are placeholders until those sections are built.

Profile, under List settings, has a Lists transition choice: Slide, Slide up, Slide down, Flip, Zoom in, Zoom out, and From card. It changes only the move between the open list and the Lists selection page. Slide is the default and is the existing side motion. From card grows the tapped list card, or the All Items button, into the full list page, and the chevron shrinks that page back into the same card. If that card is not on screen, the move falls back to Zoom out. Other page changes keep their own slides.

Shop Mode is off the current app. Its trip code stays for a later rebuild:

- `lib/providers/shopping_provider.dart`
- `lib/screens/shopping_mode_screen.dart`
- `lib/engine/shopping_mode_engine.dart`
- `lib/widgets/shopping_item_tile.dart`
- `lib/widgets/shopping_store_picker.dart`

A later rebuild can restore the Shop tab and Shop this. Until then, All Shopping is the shopping view.

The combined view does not get a tab.

## 9. Theme

The first appearance control is light, dark, or match the phone, as in section 3.

The theme engine is later. It is the place for a chosen accent and saved custom themes. It is not part of the phone-app finish. Dark colors that already exist are what the first control switches.

## 10. Voice

First, the voice icon in quick add fills the field from speech and then uses the shopping parser. The person can edit the text before it saves.

Later, a Siri shortcut and a Google Assistant action add one spoken item to the last shopping list. Alexa, the Gemini assistant, and Home Assistant wait until there is an API for them. They are not part of the phone-app finish.

## 11. Watches

Wear OS and Apple Watch show the active shopping list, check an item off, and add one short item by voice or dictation. They do not edit details, manage stores, or open settings. This starts after the phone shopping and sharing flows are in use.

## 12. Foldables

Last, after the iOS and Android phone layouts are finished. The open list and the selection page can sit side by side. No foldable-only features before that.

## 13. Web and Mac

The read-only share page in section 6 comes with sharing.

The full web app and the Mac app come after the phone app and the watches. They use the same lists, household, and sharing rules. They are not a separate product.

## 14. Stores and aisles from the list

A shopping list can open store management and category management without going through Profile first. The screens are the ones Organize lists uses. Add, rename, reorder, delete, and the per-store route do not gain a second copy of the rules.

The visual pass already planned for those rows happens with this entry, not as a separate redesign.

## Order of work

The shopping-only build follows `GROCERY_ONLY_PLAN.md`, one slice at a time:

0. This product contract.
1. Lists page shows shopping lists and All Shopping.
2. New List has no type picker.
3. Organize lists opens stores and categories.
4. Combined view is All Shopping.
5. Stop creating or loading other types.
6. Delete non-shopping lists this account owns. Do not delete a list this account does not own.
7. Retire leftover type machinery.

After that shopping-only shape:

1. Combined list and the selection page layout, already specified above as All Shopping.
2. Settings home. Section 3, including light, dark, and match the phone. Export waits for section 7. Notification preferences wait for section 5.
3. Sharing finish. Sections 4, 5, 6, and 7, including the read-only web page and shared aisle routes.
4. Rebuild Shop Mode later, and store and category management from the list. Sections 8 and 14.
5. In-app voice. Section 10.
6. Watches. Section 11.
7. Full web and Mac apps. Section 13.
8. Phone assistants, then home assistants. The rest of section 10.
9. Theme engine. Section 9.
10. Foldables. Section 12.

Pantry, recipes, and a meal planner wait until after the shopping-only phone app. Suggested categories, list search, the categorization deploy, and the on-device gesture check stay on `DEVELOPMENT_PLAN.md` and can land beside the later shopping work. They do not move ahead of the shopping-only slices.
