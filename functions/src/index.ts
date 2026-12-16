import { initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { onDocumentCreated, onDocumentUpdated } from 'firebase-functions/v2/firestore';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { defineSecret } from 'firebase-functions/params';

import { alertRecipients, invitationCopy, itemAlert, itemAlertCopy } from './list_alerts';

import { CacheEntry, CacheStore, categorizeShoppingItem as resolveShoppingCategory, RateStore } from './categorize';
import { createGeminiClient } from './gemini';
import { RateWindow, consumeRate } from './rateLimit';

initializeApp();

const geminiApiKey = defineSecret('GEMINI_API_KEY');
const db = getFirestore();

const cacheStore: CacheStore = {
  async get(key: string): Promise<CacheEntry | null> {
    const snap = await db.collection('global_item_categories').doc(key).get();
    if (!snap.exists) return null;
    const data = snap.data();
    if (!data) return null;
    const expiresAt = data.expiresAt as Timestamp | undefined;
    if (!expiresAt) return null;
    return {
      category: String(data.category ?? ''),
      cleanTitle: String(data.cleanTitle ?? ''),
      extractedTags: Array.isArray(data.extractedTags)
        ? data.extractedTags.filter((tag): tag is string => typeof tag === 'string')
        : [],
      confidence: typeof data.confidence === 'number' ? data.confidence : 0,
      negative: data.negative === true,
      expiresAtMs: expiresAt.toMillis(),
    };
  },
  async set(key: string, entry: CacheEntry): Promise<void> {
    await db.collection('global_item_categories').doc(key).set({
      category: entry.category,
      cleanTitle: entry.cleanTitle,
      extractedTags: entry.extractedTags,
      confidence: entry.confidence,
      negative: entry.negative,
      expiresAt: Timestamp.fromMillis(entry.expiresAtMs),
      updatedAt: FieldValue.serverTimestamp(),
    });
  },
};

const rateStore: RateStore = {
  async consume(uid: string, limit: number, nowMs: number): Promise<boolean> {
    const ref = db.collection('users').doc(uid).collection('rate_limits').doc('categorizeShoppingItem');
    return db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const data = snap.data();
      const previous: RateWindow | null = data
        ? {
            windowStartMs: (data.windowStart as Timestamp).toMillis(),
            count: typeof data.count === 'number' ? data.count : 0,
          }
        : null;
      const decision = consumeRate(previous, nowMs, limit);
      if (decision.allowed) {
        tx.set(ref, {
          windowStart: Timestamp.fromMillis(decision.state.windowStartMs),
          count: decision.state.count,
        });
      }
      return decision.allowed;
    });
  },
};

export const categorizeShoppingItem = onCall(
  {
    secrets: [geminiApiKey],
    region: 'us-central1',
    timeoutSeconds: 30,
    memory: '256MiB',
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError('unauthenticated', 'Sign in required.');
    }
    const data = request.data as { title?: unknown; typeId?: unknown };
    const title = typeof data.title === 'string' ? data.title : '';
    const typeId = typeof data.typeId === 'string' ? data.typeId : '';
    const provider = request.auth.token.firebase?.sign_in_provider;
    return resolveShoppingCategory(
      {
        title,
        typeId,
        uid: request.auth.uid,
        anonymous: provider === 'anonymous',
        nowMs: Date.now(),
      },
      {
        cache: cacheStore,
        rates: rateStore,
        llm: createGeminiClient(geminiApiKey.value()),
      },
    );
  },
);

async function sendToUsers(
  userIds: string[],
  copy: { title: string; body: string },
  data: Record<string, string>,
): Promise<void> {
  const messaging = getMessaging();
  for (const uid of userIds) {
    const tokens = await db.collection('users').doc(uid).collection('push_tokens').get();
    const values = tokens.docs.map((doc) => doc.id).filter((token) => token.length > 0);
    if (values.length === 0) continue;
    const result = await messaging.sendEachForMulticast({
      tokens: values,
      notification: copy,
      data,
    });
    const stale = result.responses
      .map((response, index) => (response.success ? null : values[index]))
      .filter((token): token is string => token != null);
    await Promise.all(
      stale.map((token) => db.collection('users').doc(uid).collection('push_tokens').doc(token).delete()),
    );
  }
}

export const notifyListItemCreated = onDocumentCreated(
  { document: 'lists/{listId}/items/{itemId}', region: 'us-central1' },
  async (event) => {
    const after = event.data?.data() as Record<string, unknown> | undefined;
    const alert = itemAlert(null, after ?? null);
    if (!alert) return;
    await notifyEditors(event.params.listId, alert);
  },
);

export const notifyListItemUpdated = onDocumentUpdated(
  { document: 'lists/{listId}/items/{itemId}', region: 'us-central1' },
  async (event) => {
    const before = event.data?.before.data() as Record<string, unknown> | undefined;
    const after = event.data?.after.data() as Record<string, unknown> | undefined;
    const alert = itemAlert(before ?? null, after ?? null);
    if (!alert) return;
    await notifyEditors(event.params.listId, alert);
  },
);

async function notifyEditors(listId: string, alert: ReturnType<typeof itemAlert>): Promise<void> {
  if (!alert) return;
  const list = await db.collection('lists').doc(listId).get();
  const data = list.data();
  if (!data) return;
  const recipients = alertRecipients(data.editors, alert.actorId);
  if (recipients.length === 0) return;
  const profiles = data.editorProfiles;
  const actorName = profiles && typeof profiles === 'object'
    ? String((profiles as Record<string, unknown>)[alert.actorId] ?? '')
    : '';
  const listName = typeof data.name === 'string' ? data.name : '';
  await sendToUsers(recipients, itemAlertCopy(listName, actorName, alert), { listId });
}

export const notifyInvitation = onDocumentCreated(
  { document: 'users/{uid}/invitations/{invitationId}', region: 'us-central1' },
  async (event) => {
    const data = event.data?.data();
    if (!data) return;
    const invitedBy = typeof data.invitedBy === 'string' ? data.invitedBy : '';
    if (invitedBy && invitedBy === event.params.uid) return;
    const listName = typeof data.listName === 'string' ? data.listName : '';
    const listId = typeof data.listId === 'string' ? data.listId : '';
    await sendToUsers([event.params.uid], invitationCopy(listName), listId ? { listId } : {});
  },
);
