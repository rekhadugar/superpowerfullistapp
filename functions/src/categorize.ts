import { isCanonicalAisle, shoppingTypeId } from './aisles';
import { dictionaryKey } from './dictionaryKey';
import { isGibberish } from './gibberish';
import { rateLimitFor } from './rateLimit';

export const positiveTtlMs = 90 * 24 * 60 * 60 * 1000;
export const negativeTtlMs = 14 * 24 * 60 * 60 * 1000;
export const highConfidence = 0.7;

export type CacheEntry = {
  category: string;
  cleanTitle: string;
  extractedTags: string[];
  confidence: number;
  negative: boolean;
  expiresAtMs: number;
};

export type CacheStore = {
  get(key: string): Promise<CacheEntry | null>;
  set(key: string, entry: CacheEntry): Promise<void>;
};

export type RateStore = {
  consume(uid: string, limit: number, nowMs: number): Promise<boolean>;
};

export type LlmSuggestion = {
  category: string;
  cleanTitle: string;
  extractedTags: string[];
  confidence: number;
};

export type LlmClient = {
  categorize(title: string): Promise<LlmSuggestion>;
};

export type CategorizeRequest = {
  title: string;
  typeId: string;
  uid: string;
  anonymous: boolean;
  nowMs: number;
};

export type CategorizeResponse = {
  applied: boolean;
  reason: string;
  dictionaryKey: string;
  category?: string;
  cleanTitle?: string;
  extractedTags?: string[];
  confidence?: number;
  cached: boolean;
};

function skipped(reason: string, key = ''): CategorizeResponse {
  return { applied: false, reason, dictionaryKey: key, cached: false };
}

function fromCache(entry: CacheEntry, key: string): CategorizeResponse {
  if (entry.negative) {
    return { applied: false, reason: 'negative_cache', dictionaryKey: key, cached: true };
  }
  return {
    applied: true,
    reason: 'cache',
    dictionaryKey: key,
    category: entry.category,
    cleanTitle: entry.cleanTitle,
    extractedTags: tagsOutsideTitle(entry.extractedTags, entry.cleanTitle),
    confidence: entry.confidence,
    cached: true,
  };
}

export function tagsOutsideTitle(tags: string[], title: string): string[] {
  const hay = title.toLowerCase();
  return tags.filter((tag) => !titleContainsTag(hay, tag));
}

function titleContainsTag(haystack: string, tag: string): boolean {
  const needle = tag.trim().toLowerCase().replace(/\s+/g, ' ');
  if (needle.length === 0) return true;
  const body = needle.split(' ').map(escapeRegExp).join('\\s+');
  return new RegExp(`\\b${body}\\b`).test(haystack);
}

function escapeRegExp(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

export function normalizeSuggestion(raw: LlmSuggestion, nowMs: number): CacheEntry {
  const category = isCanonicalAisle(raw.category) ? raw.category : 'Everything Else';
  const confidence = Number.isFinite(raw.confidence)
    ? Math.min(1, Math.max(0, raw.confidence))
    : 0;
  const cleanTitle = raw.cleanTitle.trim().slice(0, 80);
  const extractedTags = tagsOutsideTitle(
    raw.extractedTags.map((tag) => tag.trim()).filter((tag) => tag.length > 0),
    cleanTitle,
  ).slice(0, 8);
  const negative = !isCanonicalAisle(raw.category) || confidence < highConfidence;
  return {
    category,
    cleanTitle,
    extractedTags,
    confidence,
    negative,
    expiresAtMs: nowMs + (negative ? negativeTtlMs : positiveTtlMs),
  };
}

export async function categorizeShoppingItem(
  request: CategorizeRequest,
  deps: { cache: CacheStore; rates: RateStore; llm: LlmClient },
): Promise<CategorizeResponse> {
  const title = request.title.trim();
  if (request.typeId !== shoppingTypeId) return skipped('not_shopping');
  if (title.length === 0 || title.length > 200) return skipped('invalid');
  if (isGibberish(title)) return skipped('gibberish');
  const key = dictionaryKey(title);
  if (key.length === 0) return skipped('invalid');

  const cached = await deps.cache.get(key);
  if (cached && cached.expiresAtMs > request.nowMs) {
    return fromCache(cached, key);
  }

  const allowed = await deps.rates.consume(
    request.uid,
    rateLimitFor(request.anonymous),
    request.nowMs,
  );
  if (!allowed) {
    return skipped('rate_limited', key);
  }

  let suggestion: LlmSuggestion;
  try {
    suggestion = await deps.llm.categorize(title);
  } catch {
    return skipped('llm_failed', key);
  }

  const entry = normalizeSuggestion(suggestion, request.nowMs);
  await deps.cache.set(key, entry);
  if (entry.negative) {
    return {
      applied: false,
      reason: 'low_confidence',
      dictionaryKey: key,
      confidence: entry.confidence,
      cached: false,
    };
  }
  return {
    applied: true,
    reason: 'llm',
    dictionaryKey: key,
    category: entry.category,
    cleanTitle: entry.cleanTitle,
    extractedTags: entry.extractedTags,
    confidence: entry.confidence,
    cached: false,
  };
}
