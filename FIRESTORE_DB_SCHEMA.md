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

**Subcollection:** `/users/{uid}/invitations/{invitationId}`
Stores pending share requests sent by other users.

```json
{
  "listId": "string",
  "listName": "string",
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
* **`ownerId`:** Enforces destructive permissions (only this UID can delete the document and its subcollections).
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
  "quantity": "number (integer)",
  "unit": "string",
  "nWrap": "number (integer)",
  "nTagRows": "number (integer)",
  "typeOrder": "number (float)",
  "categoryOrder": "number (float)",
  "globalCustomOrder": "number (float)"
}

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
* App appends User B's `uid` to `/lists/{listId}` -> `editors` via `FieldValue.arrayUnion`.
* App deletes the invitation document from User B's subcollection.


5. **Sync:** User B's `MacroListProvider` automatically pulls the list into view because their UID is now in the `editors` array.

### 3.3. Collaborative Synchronization

* Because `ListProvider` listens to `/lists/{listId}/items`, any CRUD operation (adding an item, checking it off, modifying quantity) executed by User A is instantly broadcast via Firestore's real-time socket to User B's device.
* **Optimistic Updates:** The UI mutates instantly, while `WriteBatch` operations sync to the cloud in the background.

### 3.4. Lifecycle & Deletion Rules

* **Editors (Non-Owners):** Can execute `leaveList()`, which safely removes their UID from the `editors` array via `FieldValue.arrayRemove`. The list vanishes from their device, but remains intact for everyone else.
* **Owners:** Can execute `deleteList()`, which recursively wipes the `/items` subcollection via a `WriteBatch` and deletes the parent `/lists/{listId}` document entirely, destroying the list for all editors.

```

```