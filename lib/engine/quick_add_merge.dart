import '../data/mock_global_dictionary.dart';
import '../models/list_item.dart';
import 'dictionary_key.dart';
import 'item_parser.dart';
import 'item_variant.dart';
import 'suggestion_ranker.dart';

/// One suggestion per variant on this list. An active row wins over a checked
/// duplicate. Among checked duplicates, the latest check-off wins.
List<SmartItem> suggestionItemsFromList(List<ListItem> items) {
  final chosen = <String, ListItem>{};
  for (final item in items) {
    if (item.isDeleted) continue;
    final key = itemVariantKey(
      title: item.title,
      category: item.category,
      store: item.type,
      tags: item.attributeRows,
    );
    final current = chosen[key];
    if (current == null || _preferSuggestion(item, current)) {
      chosen[key] = item;
    }
  }

  final sorted = chosen.values.toList()
    ..sort((a, b) {
      final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      if (byTitle != 0) return byTitle;
      return a.type.toLowerCase().compareTo(b.type.toLowerCase());
    });
  return [
    for (final item in sorted)
      SmartItem(
        title: item.title,
        category: item.category,
        store: item.type,
        unit: item.unit,
        tags: List<String>.from(item.attributeRows),
      ),
  ];
}

bool _preferSuggestion(ListItem candidate, ListItem current) {
  if (!candidate.isCompleted && current.isCompleted) return true;
  if (candidate.isCompleted && !current.isCompleted) return false;
  if (!candidate.isCompleted) return false;
  final candidateAt = candidate.completedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  final currentAt = current.completedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  return candidateAt.isAfter(currentAt);
}

/// One quick-add row. [keepCategory] is set when the aisle belongs to this
/// list and is neither a dictionary aisle nor a Tier 1 override.
class QuickAddSuggestion {
  final String title;
  final String category;
  final String store;
  final String unit;
  final List<String> tags;
  final double quantity;
  final bool keepCategory;

  const QuickAddSuggestion({
    required this.title,
    required this.category,
    required this.store,
    required this.unit,
    required this.tags,
    required this.quantity,
    required this.keepCategory,
  });
}

const Set<String> _acronyms = {
  'aa',
  'aaa',
  'bbq',
  'hdmi',
  'led',
  'tv',
  'usb',
};

const Set<String> _groceryAisles = {
  'Produce',
  'Dairy & Eggs',
  'Meat & Seafood',
  'Bakery & Bread',
  'Pantry & Dry Goods',
  'Canned & Jarred',
  'Condiments & Spices',
  'Breakfast & Cereal',
  'Snacks & Sweets',
  'Beverages',
  'Frozen',
  'Deli & Prepared Foods',
};

/// Title case for a dictionary key. Acronyms stay uppercase. The lookup key
/// is unchanged: `dictionaryKey` of the result is the original key.
String formatSuggestionTitle(String key) {
  return key
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .map(_formatWord)
      .join(' ');
}

String _formatWord(String word) {
  final lower = word.toLowerCase();
  if (_acronyms.contains(lower)) return lower.toUpperCase();
  final units = word.codeUnits;
  for (var i = 0; i < units.length; i++) {
    final unit = units[i];
    final isLetter = (unit >= 0x41 && unit <= 0x5a) || (unit >= 0x61 && unit <= 0x7a);
    if (!isLetter) continue;
    final upper = unit >= 0x61 ? unit - 0x20 : unit;
    final rest = word.substring(i + 1).toLowerCase();
    return '${word.substring(0, i)}${String.fromCharCode(upper)}$rest';
  }
  return word;
}

/// Shopping suggestions come from the open list, Tier 1 overrides, and the
/// synced dictionary. A list that is not shopping uses the open list only.
///
/// The match runs on the item text after a leading quantity, unit, or store
/// is removed. That typed amount and store are copied onto every row.
List<QuickAddSuggestion> buildQuickAddSuggestions({
  required String rawQuery,
  required List<SmartItem> personal,
  required Map<String, String> dictionary,
  required Map<String, String> overrides,
  required List<String> knownStores,
  required bool shoppingList,
  int limit = SuggestionRanker.correctionLimit,
}) {
  final dictionaryKeys = shoppingList ? dictionary.keys.toSet() : const <String>{};
  final parsed = parseShoppingInput(
    rawQuery,
    knownStores: shoppingList
        ? shoppingKnownStores(
            text: rawQuery,
            configured: knownStores,
            dictionaryKeys: dictionaryKeys,
          )
        : knownStores,
    dictionaryKeys: dictionaryKeys,
  );
  final itemQuery = parsed.title.trim();
  if (itemQuery.length < SuggestionRanker.minLengthForCorrection) return const <QuickAddSuggestion>[];

  final rows = <_SuggestionRow>[];
  final covered = <String>{};
  for (final item in personal) {
    final key = dictionaryKey(item.title);
    if (key.isNotEmpty) covered.add(key);
    rows.add(_personalRow(item, key, shoppingList ? dictionary : const {}, shoppingList ? overrides : const {}));
  }
  if (shoppingList) {
    dictionary.forEach((key, aisle) {
      if (key.isEmpty || covered.contains(key)) return;
      final override = overrides[key]?.trim();
      rows.add(_catalogRow(
        key: key,
        category: override == null || override.isEmpty ? aisle : override,
        preferred: override != null && override.isNotEmpty,
      ));
    });
    overrides.forEach((key, aisle) {
      final category = aisle.trim();
      if (key.isEmpty || category.isEmpty || covered.contains(key) || dictionary.containsKey(key)) return;
      rows.add(_catalogRow(key: key, category: category, preferred: true));
    });
  }

  final scored = SuggestionRanker.score(
    query: itemQuery,
    candidates: rows,
    titleOf: (row) => row.matchTitle,
  );
  scored.sort((a, b) {
    final aFuzzy = a.kind == SuggestionRanker.correctionKind ? 1 : 0;
    final bFuzzy = b.kind == SuggestionRanker.correctionKind ? 1 : 0;
    final byPhase = aFuzzy.compareTo(bFuzzy);
    if (byPhase != 0) return byPhase;
    final byBand = (a.item.preferred ? 0 : 1).compareTo(b.item.preferred ? 0 : 1);
    if (byBand != 0) return byBand;
    final byKind = a.kind.compareTo(b.kind);
    if (byKind != 0) return byKind;
    if (aFuzzy == 1) {
      final byDistance = a.distance.compareTo(b.distance);
      if (byDistance != 0) return byDistance;
    }
    final byLength = a.title.length.compareTo(b.title.length);
    if (byLength != 0) return byLength;
    final byAisle = _aisleRank(a.item.category).compareTo(_aisleRank(b.item.category));
    if (byAisle != 0) return byAisle;
    final byTitle = a.title.compareTo(b.title);
    if (byTitle != 0) return byTitle;
    return a.index.compareTo(b.index);
  });

  final typedStore = parsed.store?.trim();
  final typedUnit = parsed.unit?.trim();
  final quantity = parsed.quantity ?? 0;
  return [
    for (final hit in scored.take(limit))
      QuickAddSuggestion(
        title: hit.item.displayTitle,
        category: hit.item.category,
        store: typedStore != null && typedStore.isNotEmpty ? typedStore : hit.item.store,
        unit: typedUnit != null && typedUnit.isNotEmpty ? typedUnit : hit.item.unit,
        tags: hit.item.tags,
        quantity: quantity,
        keepCategory: hit.item.keepCategory,
      ),
  ];
}

_SuggestionRow _personalRow(
  SmartItem item,
  String key,
  Map<String, String> dictionary,
  Map<String, String> overrides,
) {
  final override = key.isEmpty ? null : overrides[key]?.trim();
  final aisle = key.isEmpty ? null : dictionary[key]?.trim();
  final String category;
  final bool keepCategory;
  if (override != null && override.isNotEmpty) {
    category = override;
    keepCategory = false;
  } else if (aisle != null && aisle.isNotEmpty) {
    category = aisle;
    keepCategory = false;
  } else {
    category = item.category;
    keepCategory = true;
  }
  final unit = item.unit.trim().isEmpty ? 'pcs' : item.unit.trim();
  return _SuggestionRow(
    matchTitle: item.title,
    displayTitle: item.title.trim(),
    category: category,
    store: item.store.trim().isEmpty ? 'Any' : item.store.trim(),
    unit: unit,
    tags: item.tags,
    preferred: true,
    keepCategory: keepCategory,
  );
}

_SuggestionRow _catalogRow({
  required String key,
  required String category,
  required bool preferred,
}) {
  return _SuggestionRow(
    matchTitle: key,
    displayTitle: formatSuggestionTitle(key),
    category: category,
    store: 'Any',
    unit: 'pcs',
    tags: const [],
    preferred: preferred,
    keepCategory: false,
  );
}

int _aisleRank(String category) => _groceryAisles.contains(category) ? 0 : 1;

class _SuggestionRow {
  final String matchTitle;
  final String displayTitle;
  final String category;
  final String store;
  final String unit;
  final List<String> tags;
  final bool preferred;
  final bool keepCategory;

  const _SuggestionRow({
    required this.matchTitle,
    required this.displayTitle,
    required this.category,
    required this.store,
    required this.unit,
    required this.tags,
    required this.preferred,
    required this.keepCategory,
  });
}
