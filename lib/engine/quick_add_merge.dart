import '../data/mock_global_dictionary.dart';
import '../models/list_item.dart';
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

/// Personal rows come first. A dictionary name already on this list is omitted.
List<SmartItem> mergeQuickAddSuggestions({
  required String query,
  required List<SmartItem> personal,
  required List<SmartItem> dictionary,
  int limit = SuggestionRanker.correctionLimit,
}) {
  final personalHits = SuggestionRanker.rank(
    query: query,
    candidates: personal,
    titleOf: (item) => item.title,
  );
  final dictionaryHits = SuggestionRanker.rank(
    query: query,
    candidates: dictionary,
    titleOf: (item) => item.title,
    limit: limit,
  );

  final personalTitles = <String>{};
  final seenDictionaryTitles = <String>{};
  final results = <SmartItem>[];

  for (final item in personalHits) {
    if (results.length >= limit) return results;
    final title = item.title.toLowerCase().trim();
    if (title.isEmpty) continue;
    personalTitles.add(title);
    results.add(item);
  }
  for (final item in dictionaryHits) {
    if (results.length >= limit) return results;
    final title = item.title.toLowerCase().trim();
    if (title.isEmpty || personalTitles.contains(title) || !seenDictionaryTitles.add(title)) continue;
    results.add(item);
  }
  return results;
}
