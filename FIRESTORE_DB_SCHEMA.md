```markdown
# Listicle V2: Firestore Database Schema & Collaborative Data Flow

## 1. Architectural Overview
Listicle V2 utilizes a flattened, top-level NoSQL structure to support real-time collaboration. By moving lists out of private user subcollections and into a shared root collection, the architecture allows multiple authenticated users to query, read, and write to the exact same documents simultaneously. Access control is handled at the document level using the `editors` array and `ownerId`.

---

## 2. Firestore Schema

### 2.1. `users` Collection
Stores core identity data and private subcollections for individual users.

**Document Path:** `/users/{uid}`
```json
{
  "email": "string",
  "displayName": "string",
  "lastLogin": "timestamp"
}

```

**Subcollection:** `/users/{uid}/push_tokens/{token}`

One phone push token. Only that user may read or write it. The alert function reads these tokens with the Admin SDK.

```json
{
  "updatedAt": "timestamp"
}
```

**Subcollection:** `/users/{uid}/category_overrides/{key}`

The key is the shared dictionary key (singular, lowercase, no quantity or store). Only that user may read or write it.

```json
{
  "category": "string",
  "updatedAt": "timestamp"
}
```

**Subcollection:** `/users/{uid}/invitations/{invitationId}`
Stores pending share requests sent by other users.

```json
{
  "listId": "string",
  "listName": "string",
  "typeId": "string (sys_shopping on a new share; older invitations may omit it)",
  "invitedBy": "string (uid)",
  "status": "string (e.g., 'pending')",
  "timestamp": "timestamp"
}

```

---

### 2.2. `lists` Collection (Shared Collaborative Hub)

The root collection housing all lists across the entire platform. Users query this collection using `arrayContains` on the `editors` field.

**Document Path:** `/lists/{listId}`

```json
{
  "id": "string",
  "name": "string",
  "typeId": "string (e.g., 'sys_shopping')",
  "displayOrder": "number (float)",
  "createdAt": "timestamp",
  "updatedAt": "timestamp",
  "editors": ["string (uid 1)", "string (uid 2)"], 
  "ownerId": "string (uid)",
  "activeItemCount": "number (integer)",
  "totalItemCount": "number (integer)"
}

```

* **`editors`:** Drives the read/write security rules and powers the native offline-cache queries.
* **`ownerId`:** Enforces destructive permissions. Only this UID can delete the document and its items. The owner can set `ownerId` to someone who is already an editor. That write changes nothing else. The previous owner stays an editor until they leave.
* **`updatedAt`:** The last change to the list itself, such as a rename, a share, or a reorder. Adding or checking an item does not move it. A list written before this field uses `createdAt`.
* **`totalItemCount`:** Items still on the list, including checked ones. `-1` means the count has not been stored yet. `activeItemCount` is the same set with checked items left out.

**Subcollection:** `/lists/{listId}/items/{itemId}`
Houses the actual list items. By decoupling items from the user profile, all `editors` subscribe to this exact path for real-time `snapshots()`.

```json
{
  "id": "string",
  "title": "string",
  "attributeRows": ["string (tag 1)", "string (tag 2)"],
  "category": "string (Axis 2 mapping)",
  "type": "string (Axis 1 mapping)",
  "locations": ["string"],
  "excludedLocations": ["string"],
  "isCompleted": "boolean",
  "isDeleted": "boolean",
  "completedAt": "timestamp (nullable)",
  "completionLog": [
    {
      "at": "timestamp",
      "title": "string",
      "category": "string",
      "type": "string",
      "attributeRows": ["string"],
      "unit": "string",
      "quantity": "number"
    }
  ],
  "quantity": "number (double; older integers still read)",
  "categorizationSource": "string or null (override, dictionary, cloud_llm, fallback_gibberish, fallback_miss, manual)",
  "unit": "string",
  "nWrap": "number (integer)",
  "nTagRows": "number (integer)",
  "typeOrder": "number (float)",
  "categoryOrder": "number (float)",
  "globalCustomOrder": "number (float)",
  "updatedBy": "string (uid of the person who last wrote this item; older items may omit it)"
}

```

---

### 2.3. `app_config/categorization_manifest`

One document. Authenticated users, including anonymous guests, may read it. Client writes are denied. Publish it with the Admin SDK or the Firebase console after uploading a new gzip.

**Document Path:** `/app_config/categorization_manifest`

```json
{
  "dictionaryVersion": 2,
  "storagePath": "app_assets/categorization/item_dictionary_v2.json.gz",
  "sha256": "32cdff165a1178f49290049e0045f84aac648e471acd7b9af4cb62f10d6fcc85",
  "updatedAt": "timestamp"
}
```

* **`dictionaryVersion`:** Integer. The client downloads only when this is newer than the local copy.
* **`storagePath`:** Object path inside the default bucket `listicle-36491.firebasestorage.app`.
* **`sha256`:** Hash of the gzip bytes, printed by `dart run scripts/taxonomy/build_dictionary.dart`.
* **`updatedAt`:** Server timestamp of that publish.

### 2.3.1 `global_item_categories/{key}`

Admin SDK only. Clients cannot read or write it. The key is the shared dictionary key. A positive entry lasts 90 days and a negative entry lasts 14 days.

```json
{
  "category": "string",
  "cleanTitle": "string",
  "extractedTags": ["string"],
  "confidence": "number",
  "negative": "boolean",
  "expiresAt": "timestamp",
  "updatedAt": "timestamp"
}
```

### 2.3.2 `/users/{uid}/rate_limits/categorizeShoppingItem`

Admin SDK only. Counts uncached model calls in the current hour. A cache hit does not write this document.

```json
{
  "windowStart": "timestamp",
  "count": "number"
}
```

Client reads and writes of `/global_dictionary` are denied.

### 2.4. Storage `app_assets/categorization/`

Authenticated read, client write denied. The current suggestion file `dictionaries/clean_global_dictionary.json` stays readable until the client downloader moves to the versioned object. Rules live in `firestore.rules` and `storage.rules`.

Build the artifact, then upload it. Leave the previous gzip in the bucket. The manifest is an Admin SDK write. A dictionary publish does not redeploy the rules.

```
dart run scripts/taxonomy/build_dictionary.dart
gcloud storage cp scripts/taxonomy/out/item_dictionary_v2.json.gz gs://listicle-36491.firebasestorage.app/app_assets/categorization/item_dictionary_v2.json.gz
```

---

## 3. Data Flow & Event Lifecycles

### 3.1. List Creation

1. User creates a list.
2. App generates a `MacroList` with the creator's UID populated in *both* the `editors` array and the `ownerId` string.
3. Written directly to `/lists/{listId}`.

### 3.2. The Invitation Handshake

1. **Send:** User A opens the Share Sheet and enters User B's email. App queries `users` by email to get User B's `uid`.
2. **Delivery:** App writes an invitation document to `/users/{User B uid}/invitations/`.
3. **Receipt:** User B's `ProfileScreen` stream listener detects the new document and renders the UI.
4. **Acceptance Transaction:**
* App appends User B's `uid` to `/lists/{listId}` -> `editors` via `FieldValue.arrayUnion`, and writes that person's profile name. It does not read the list first. Rules allow that read only after User B is an editor.
* App deletes the invitation document from User B's subcollection. A failed editor write leaves the invitation in place.


5. **Sync:** User B's `MacroListProvider` automatically pulls the list into view because their UID is now in the `editors` array.

### 3.3. Collaborative Synchronization

* Because `ListProvider` listens to `/lists/{listId}/items`, any CRUD operation (adding an item, checking it off, modifying quantity) executed by User A is instantly broadcast via Firestore's real-time socket to User B's device.
* **Optimistic Updates:** The UI mutates instantly, while `WriteBatch` operations sync to the cloud in the background.

### 3.4. Lifecycle & Deletion Rules

* **Editors (Non-Owners):** Can execute `leaveList()`, which safely removes their UID from the `editors` array via `FieldValue.arrayRemove`. The list vanishes from their device, but remains intact for everyone else.
* **Owners:** Can execute `deleteList()`, which deletes the `/items` subcollection first and then the parent `/lists/{listId}` document, destroying the list for all editors. An owner can also pass `ownerId` to an editor who is already on the list.
* **Account deletion:** The person deletes lists they alone own, leaves lists someone else owns, and must pass or delete any list they own that other people still use. Their user document, invitations, and category overrides are then deleted. The signed-in auth user is deleted after that.

```

```