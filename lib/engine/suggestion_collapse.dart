import '../data/mock_global_dictionary.dart';

/// One suggestion per title. The category is the one that appears most often.
/// Ties keep the category of the first matching row.
List<SmartItem> collapseSuggestionsByTitle(Iterable<SmartItem> items, {int? limit}) {
  final groups = <String, List<SmartItem>>{};
  final order = <String>[];

  for (final item in items) {
    final key = item.title.trim().toLowerCase();
    if (key.isEmpty) continue;
    if (!groups.containsKey(key)) order.add(key);
    groups.putIfAbsent(key, () => []).add(item);
  }

  final collapsed = <SmartItem>[
    for (final key in order) _representative(groups[key]!),
  ];
  if (limit == null || collapsed.length <= limit) return collapsed;
  return collapsed.take(limit).toList();
}

SmartItem _representative(List<SmartItem> variants) {
  final counts = <String, int>{};
  for (final item in variants) {
    final category = item.category.trim().toLowerCase();
    counts[category] = (counts[category] ?? 0) + 1;
  }

  SmartItem chosen = variants.first;
  var bestCount = 0;
  final seen = <String>{};
  for (final item in variants) {
    final category = item.category.trim().toLowerCase();
    if (!seen.add(category)) continue;
    final count = counts[category] ?? 0;
    if (count > bestCount) {
      chosen = item;
      bestCount = count;
    }
  }

  return SmartItem(
    title: variants.first.title.trim(),
    category: chosen.category,
    store: chosen.store,
    unit: chosen.unit,
    tags: chosen.tags,
  );
}
