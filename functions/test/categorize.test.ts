import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import {
  CacheEntry,
  CacheStore,
  categorizeShoppingItem,
  LlmClient,
  LlmSuggestion,
  negativeTtlMs,
  positiveTtlMs,
} from '../src/categorize';
import { dictionaryKey } from '../src/dictionaryKey';
import { isGibberish } from '../src/gibberish';
import { parseModelJson } from '../src/gemini';
import { consumeRate, hourMs } from '../src/rateLimit';

const now = Date.parse('2026-12-09T21:00:00Z');

class MemoryCache implements CacheStore {
  readonly values = new Map<string, CacheEntry>();
  async get(key: string): Promise<CacheEntry | null> {
    return this.values.get(key) ?? null;
  }
  async set(key: string, entry: CacheEntry): Promise<void> {
    this.values.set(key, entry);
  }
}

class MemoryRates {
  readonly windows = new Map<string, { windowStartMs: number; count: number }>();
  calls = 0;
  async consume(uid: string, limit: number, nowMs: number): Promise<boolean> {
    this.calls += 1;
    const decision = consumeRate(this.windows.get(uid) ?? null, nowMs, limit);
    this.windows.set(uid, decision.state);
    return decision.allowed;
  }
}

function llm(suggestion: LlmSuggestion): LlmClient & { calls: number } {
  const client = {
    calls: 0,
    async categorize(): Promise<LlmSuggestion> {
      client.calls += 1;
      return suggestion;
    },
  };
  return client;
}

function request(overrides: Partial<Parameters<typeof categorizeShoppingItem>[0]> = {}) {
  return {
    title: 'organic quinoa flakes',
    typeId: 'sys_shopping',
    uid: 'user-1',
    anonymous: false,
    nowMs: now,
    ...overrides,
  };
}

describe('dictionary key and gibberish', () => {
  it('singularizes the same way as the app', () => {
    assert.equal(dictionaryKey('tomatoes'), 'tomato');
    assert.equal(dictionaryKey('berries'), 'berry');
    assert.equal(dictionaryKey('hummus'), 'hummus');
    assert.equal(dictionaryKey('oats'), 'oats');
    assert.equal(dictionaryKey('jeans'), 'jeans');
    assert.equal(dictionaryKey('grits'), 'grits');
    assert.equal(dictionaryKey('glasses'), 'glasses');
    assert.equal(dictionaryKey('peaches'), 'peach');
    assert.equal(dictionaryKey('dishes'), 'dish');
    assert.equal(dictionaryKey('boxes'), 'box');
    assert.equal(dictionaryKey('quiches'), 'quiche');
    assert.equal(dictionaryKey('douches'), 'douche');
    assert.equal(dictionaryKey('pickaxes'), 'pickaxe');
    assert.equal(dictionaryKey('2% Milk'), '2% milk');
    assert.equal(dictionaryKey('Breads & Buns'), 'bread and bun');
  });

  it('treats keyboard smash and symbol strings as gibberish', () => {
    assert.equal(isGibberish('asdfghjkl'), true);
    assert.equal(isGibberish('12345'), true);
    assert.equal(isGibberish('Roma Tomatoes'), false);
  });
});

describe('categorizeShoppingItem', () => {
  it('does not call the model for other list types or gibberish', async () => {
    const model = llm({ category: 'Produce', cleanTitle: 'x', extractedTags: [], confidence: 1 });
    const rates = new MemoryRates();
    const tasks = await categorizeShoppingItem(request({ typeId: 'sys_tasks' }), {
      cache: new MemoryCache(),
      rates,
      llm: model,
    });
    const smash = await categorizeShoppingItem(request({ title: 'asdfghjkl' }), {
      cache: new MemoryCache(),
      rates,
      llm: model,
    });
    assert.equal(tasks.reason, 'not_shopping');
    assert.equal(smash.reason, 'gibberish');
    assert.equal(model.calls, 0);
    assert.equal(rates.calls, 0);
  });

  it('returns a fresh positive cache without spending a rate slot', async () => {
    const cache = new MemoryCache();
    const key = dictionaryKey('organic quinoa flakes');
    cache.values.set(key, {
      category: 'Pantry & Dry Goods',
      cleanTitle: 'Quinoa Flakes',
      extractedTags: ['organic'],
      confidence: 0.91,
      negative: false,
      expiresAtMs: now + positiveTtlMs,
    });
    const model = llm({ category: 'Produce', cleanTitle: 'nope', extractedTags: [], confidence: 1 });
    const rates = new MemoryRates();
    const result = await categorizeShoppingItem(request(), { cache, rates, llm: model });
    assert.equal(result.applied, true);
    assert.equal(result.cached, true);
    assert.equal(result.category, 'Pantry & Dry Goods');
    assert.deepEqual(result.extractedTags, ['organic']);
    assert.equal(result.cleanTitle, 'Quinoa Flakes');
    assert.equal(model.calls, 0);
    assert.equal(rates.calls, 0);
  });

  it('skips the model while a negative cache is fresh', async () => {
    const cache = new MemoryCache();
    const key = dictionaryKey('organic quinoa flakes');
    cache.values.set(key, {
      category: 'Everything Else',
      cleanTitle: '',
      extractedTags: [],
      confidence: 0.2,
      negative: true,
      expiresAtMs: now + negativeTtlMs,
    });
    const model = llm({ category: 'Produce', cleanTitle: 'Quinoa', extractedTags: [], confidence: 1 });
    const result = await categorizeShoppingItem(request(), {
      cache,
      rates: new MemoryRates(),
      llm: model,
    });
    assert.equal(result.reason, 'negative_cache');
    assert.equal(result.applied, false);
    assert.equal(model.calls, 0);
  });

  it('stores the full payload for 90 days when confidence is high', async () => {
    const cache = new MemoryCache();
    const model = llm({
      category: 'Electronics & Tech',
      cleanTitle: 'PlayStation 5',
      extractedTags: ['1 TB Model', 'Wherever its cheaper'],
      confidence: 0.84,
    });
    const result = await categorizeShoppingItem(
      request({ title: 'Playstation 5 1 TB Model from wherever its cheaper' }),
      { cache, rates: new MemoryRates(), llm: model },
    );
    const key = dictionaryKey('Playstation 5 1 TB Model from wherever its cheaper');
    const stored = cache.values.get(key);
    assert.equal(result.applied, true);
    assert.equal(stored?.negative, false);
    assert.equal(stored?.expiresAtMs, now + positiveTtlMs);
    assert.equal(stored?.cleanTitle, 'PlayStation 5');
    assert.deepEqual(stored?.extractedTags, ['1 TB Model', 'Wherever its cheaper']);
  });

  it('drops a tag that repeats the cleaned title and keeps a strength', async () => {
    const cache = new MemoryCache();
    const model = llm({
      category: 'Personal Care & Beauty',
      cleanTitle: 'Pod Juice Berry Blast Salt Nic',
      extractedTags: ['Salt nic', '55 mg'],
      confidence: 0.9,
    });
    const result = await categorizeShoppingItem(
      request({ title: 'Pod Juice Berry Blast Salt Nic' }),
      { cache, rates: new MemoryRates(), llm: model },
    );
    assert.deepEqual(result.extractedTags, ['55 mg']);
    const stored = cache.values.get(dictionaryKey('Pod Juice Berry Blast Salt Nic'));
    assert.deepEqual(stored?.extractedTags, ['55 mg']);
  });

  it('stores a 14 day negative cache when confidence is low or the aisle is unknown', async () => {
    const cache = new MemoryCache();
    const model = llm({
      category: 'Not An Aisle',
      cleanTitle: 'Widget',
      extractedTags: [],
      confidence: 0.99,
    });
    const result = await categorizeShoppingItem(request({ title: 'mystery widget' }), {
      cache,
      rates: new MemoryRates(),
      llm: model,
    });
    const stored = cache.values.get(dictionaryKey('mystery widget'));
    assert.equal(result.applied, false);
    assert.equal(result.reason, 'low_confidence');
    assert.equal(stored?.negative, true);
    assert.equal(stored?.expiresAtMs, now + negativeTtlMs);
  });

  it('allows 20 model calls for a Google user and 5 for a guest', async () => {
    const model = llm({ category: 'Produce', cleanTitle: 'Tomato', extractedTags: [], confidence: 0.2 });
    const google = new MemoryRates();
    for (let i = 0; i < 20; i++) {
      const result = await categorizeShoppingItem(request({ title: `tomato brand ${i}` }), {
        cache: new MemoryCache(),
        rates: google,
        llm: model,
      });
      assert.equal(result.reason, 'low_confidence');
    }
    const blocked = await categorizeShoppingItem(request({ title: 'tomato brand extra' }), {
      cache: new MemoryCache(),
      rates: google,
      llm: model,
    });
    assert.equal(blocked.reason, 'rate_limited');

    const guest = new MemoryRates();
    for (let i = 0; i < 5; i++) {
      await categorizeShoppingItem(request({ title: `guest item ${i}`, anonymous: true, uid: 'guest' }), {
        cache: new MemoryCache(),
        rates: guest,
        llm: model,
      });
    }
    const guestBlocked = await categorizeShoppingItem(
      request({ title: 'guest item extra', anonymous: true, uid: 'guest' }),
      { cache: new MemoryCache(), rates: guest, llm: model },
    );
    assert.equal(guestBlocked.reason, 'rate_limited');
    assert.equal(consumeRate({ windowStartMs: now, count: 20 }, now + hourMs, 20).allowed, true);
  });
});

describe('parseModelJson', () => {
  it('keeps the aisle, title, tags, and confidence', () => {
    const parsed = parseModelJson(
      '{"category":"Electronics & Tech","cleanTitle":"PlayStation 5","extractedTags":["1 TB"],"confidence":0.8}',
    );
    assert.equal(parsed.category, 'Electronics & Tech');
    assert.equal(parsed.cleanTitle, 'PlayStation 5');
    assert.deepEqual(parsed.extractedTags, ['1 TB']);
    assert.equal(parsed.confidence, 0.8);
  });
});
