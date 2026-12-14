import 'dictionary_key.dart';
import 'item_parser.dart';
import 'quick_add_defaults.dart';

class ShoppingResolution {
  final String title;
  final double quantity;
  final String unit;
  final String store;
  final String category;
  final List<String> tags;
  final String? categorizationSource;
  final String? overrideKey;

  const ShoppingResolution({
    required this.title,
    required this.quantity,
    required this.unit,
    required this.store,
    required this.category,
    required this.tags,
    required this.categorizationSource,
    required this.overrideKey,
  });
}

const Set<String> _modifierTokens = {
  'organic',
  'fresh',
  'the',
  'a',
  'an',
  'of',
  'and',
  'with',
  'only',
  'from',
  'at',
  'or',
};

const Map<String, String> _stateAisles = {
  'frozen': 'Frozen',
  'canned': 'Canned & Jarred',
  'dried': 'Pantry & Dry Goods',
};

const Set<String> _petWords = {'dog', 'cat', 'puppy', 'kitten', 'pet'};

const Set<String> _petHeads = {
  'shampoo',
  'treat',
  'food',
  'toy',
  'collar',
  'leash',
  'litter',
  'kibble',
};

const Set<String> _nonFoodHeads = {
  'watch',
  'band',
  'cable',
  'charger',
  'phone',
  'headphone',
  'laptop',
  'tablet',
  'battery',
  'keyboard',
  'mouse',
  'printer',
  'speaker',
  'monitor',
  'computer',
  'usb',
};

/// Tier 1 then Tier 2 for a shopping list. A list that is not shopping is returned unchanged.
ShoppingResolution resolveShoppingInput({
  required String rawTitle,
  required List<String> tags,
  required String store,
  required String category,
  required double quantity,
  required String unit,
  required bool shoppingList,
  required bool categoryManuallyChosen,
  required bool storeManuallyChosen,
  required List<String> knownStores,
  required String fallbackAisle,
  required Map<String, String> overrides,
  required Map<String, String> dictionary,
}) {
  if (!shoppingList) {
    return ShoppingResolution(
      title: rawTitle.trim(),
      quantity: quantity,
      unit: unitWhenUnsaid(null, fallback: unit),
      store: store.trim().isEmpty ? 'Any' : store.trim(),
      category: category.trim().isEmpty ? fallbackAisle : category.trim(),
      tags: tags,
      categorizationSource: null,
      overrideKey: null,
    );
  }

  final dictionaryKeys = dictionary.keys.toSet();
  final parsed = parseShoppingInput(
    rawTitle,
    knownStores: shoppingKnownStores(
      text: rawTitle,
      configured: knownStores,
      dictionaryKeys: dictionaryKeys,
    ),
    dictionaryKeys: dictionaryKeys,
  );
  final title = parsed.title.trim().isEmpty ? rawTitle.trim() : parsed.title.trim();
  final resolvedQuantity = parsed.quantity ?? quantity;
  final resolvedUnit = unitWhenUnsaid(parsed.unit, fallback: unit);
  final resolvedStore = (!storeManuallyChosen && parsed.store != null)
      ? parsed.store!
      : (store.trim().isEmpty ? 'Any' : store.trim());
  final resolvedTags = _mergeTags(tags, parsed.tags);
  final key = dictionaryKey(title);
  final fallback = fallbackAisle.trim().isEmpty ? 'Everything Else' : fallbackAisle.trim();

  if (categoryManuallyChosen) {
    final chosen = category.trim().isEmpty ? fallback : category.trim();
    return ShoppingResolution(
      title: title,
      quantity: resolvedQuantity,
      unit: resolvedUnit,
      store: resolvedStore,
      category: chosen,
      tags: resolvedTags,
      categorizationSource: 'manual',
      overrideKey: key.isEmpty ? null : key,
    );
  }

  final override = key.isEmpty ? null : overrides[key];
  if (override != null && override.trim().isNotEmpty) {
    return ShoppingResolution(
      title: title,
      quantity: resolvedQuantity,
      unit: resolvedUnit,
      store: resolvedStore,
      category: override.trim(),
      tags: resolvedTags,
      categorizationSource: 'override',
      overrideKey: null,
    );
  }

  if (parsed.gibberish || isGibberish(title)) {
    return ShoppingResolution(
      title: title,
      quantity: resolvedQuantity,
      unit: resolvedUnit,
      store: resolvedStore,
      category: fallback,
      tags: resolvedTags,
      categorizationSource: 'fallback_gibberish',
      overrideKey: null,
    );
  }

  final aisle = dictionaryAisle(key, dictionary);
  if (aisle != null) {
    return ShoppingResolution(
      title: title,
      quantity: resolvedQuantity,
      unit: resolvedUnit,
      store: resolvedStore,
      category: aisle,
      tags: resolvedTags,
      categorizationSource: 'dictionary',
      overrideKey: null,
    );
  }

  return ShoppingResolution(
    title: title,
    quantity: resolvedQuantity,
    unit: resolvedUnit,
    store: resolvedStore,
    category: fallback,
    tags: resolvedTags,
    categorizationSource: 'fallback_miss',
    overrideKey: null,
  );
}

String? dictionaryAisle(String key, Map<String, String> dictionary) {
  if (key.isEmpty) return null;
  final exact = dictionary[key];
  if (exact != null && exact.isNotEmpty) return exact;
  final words = key.split(' ').where((word) => word.isNotEmpty).toList();
  if (words.any(_petWords.contains) && words.any(_petHeads.contains)) {
    return 'Pet Supplies';
  }
  for (final word in words) {
    final aisle = _stateAisles[word];
    if (aisle != null) return aisle;
  }
  for (var start = 1; start < words.length; start++) {
    final phraseWords = words.sublist(start);
    if (phraseWords.length < 2) continue;
    final phrase = phraseWords.join(' ');
    final hit = dictionary[phrase];
    if (hit == null || hit.isEmpty) continue;
    if (hit == 'Produce' && _hasLaterNonFood(words, start)) continue;
    return hit;
  }
  final hits = <String>[];
  for (var i = 0; i < words.length; i++) {
    final word = words[i];
    if (word.length < 3 || _modifierTokens.contains(word)) continue;
    if (word == 'island' && words.contains('1000')) continue;
    final hit = dictionary[word];
    if (hit == null || hit.isEmpty) continue;
    if (hit == 'Produce' && _hasLaterNonFood(words, i)) continue;
    hits.add(hit);
  }
  if (hits.isEmpty) return null;
  final aisle = hits.first;
  if (hits.every((hit) => hit == aisle)) return aisle;
  return null;
}

/// Aisles the words in [title] can support, longest match first.
/// A full-title override or dictionary hit leads. A longer phrase outranks a
/// word inside it. Words that point at different aisles each keep a place.
List<String> applicableAisles({
  required String title,
  required Map<String, String> dictionary,
  Map<String, String> overrides = const {},
}) {
  final key = dictionaryKey(title);
  if (key.isEmpty) return const [];
  final result = <String>[];

  void add(String? aisle) {
    final clean = aisle?.trim() ?? '';
    if (clean.isEmpty || clean.toLowerCase() == 'everything else') return;
    if (result.any((existing) => existing.toLowerCase() == clean.toLowerCase())) return;
    result.add(clean);
  }

  add(overrides[key]);
  add(dictionary[key]);

  final words = key.split(' ').where((word) => word.isNotEmpty).toList();
  if (words.any(_petWords.contains) && words.any(_petHeads.contains)) {
    add('Pet Supplies');
  }
  for (final word in words) {
    add(_stateAisles[word]);
  }

  for (var length = words.length - 1; length >= 2; length--) {
    for (var start = 0; start + length <= words.length; start++) {
      final phrase = words.sublist(start, start + length).join(' ');
      final hit = dictionary[phrase];
      if (hit == 'Produce' && _hasLaterNonFood(words, start)) continue;
      add(hit);
    }
  }

  for (var i = 0; i < words.length; i++) {
    final word = words[i];
    if (word.length < 3 || _modifierTokens.contains(word)) continue;
    if (word == 'island' && words.contains('1000')) continue;
    final hit = dictionary[word];
    if (hit == 'Produce' && _hasLaterNonFood(words, i)) continue;
    add(hit);
  }

  return result;
}

bool _hasLaterNonFood(List<String> words, int index) {
  for (var i = index + 1; i < words.length; i++) {
    if (_nonFoodHeads.contains(words[i])) return true;
  }
  return false;
}

List<String> _mergeTags(List<String> existing, List<String> extracted) {
  final merged = <String>[];
  final seen = <String>{};
  for (final tag in [...existing, ...extracted]) {
    final clean = tag.trim();
    if (clean.isEmpty) continue;
    final marker = clean.toLowerCase();
    if (seen.add(marker)) merged.add(clean);
  }
  return merged;
}
