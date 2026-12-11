import '../models/list_item.dart';
import 'canonical_aisles.dart';
import 'dictionary_key.dart';
import 'item_parser.dart';
import 'store_brands.dart';
import 'store_match.dart';

class CloudCategoryResult {
  final bool applied;
  final String dictionaryKey;
  final String? category;
  final String? cleanTitle;
  final List<String> extractedTags;

  const CloudCategoryResult({
    required this.applied,
    required this.dictionaryKey,
    required this.category,
    required this.cleanTitle,
    required this.extractedTags,
  });
}

/// The cloud result is applied only while the saved item is still the miss
/// that was sent. A quantity change leaves the dictionary key alone, so it
/// can still accept the result.
bool shouldApplyCloudResult({
  required bool itemExists,
  required bool isDeleted,
  required String? categorizationSource,
  required String currentTitle,
  required CloudCategoryResult result,
}) {
  if (!result.applied) return false;
  if (!itemExists || isDeleted) return false;
  if (categorizationSource != 'fallback_miss') return false;
  final category = result.category?.trim() ?? '';
  if (!isCanonicalAisle(category)) return false;
  if (result.dictionaryKey.isEmpty) return false;
  return dictionaryKey(currentTitle) == result.dictionaryKey;
}

ListItem applyCloudResult(
  ListItem item,
  CloudCategoryResult result, {
  List<String> knownStores = const [],
  Set<String> dictionaryKeys = const {},
}) {
  final clean = result.cleanTitle?.trim() ?? '';
  final nextTitle = clean.isNotEmpty ? clean : item.title;
  final promoted = _promoteStoreTag(
    _mergeTags(item.attributeRows, _tagsOutsideTitle(result.extractedTags, nextTitle)),
    item.type,
    StoreBrands.merge(knownStores),
    dictionaryKeys,
  );
  return item.copyWith(
    title: nextTitle,
    type: promoted.store,
    category: result.category,
    attributeRows: promoted.tags,
    categorizationSource: 'cloud_llm',
  );
}

({String store, List<String> tags}) _promoteStoreTag(
  List<String> tags,
  String currentStore,
  List<String> knownStores,
  Set<String> dictionaryKeys,
) {
  if (currentStore.trim().toLowerCase() != 'any') {
    return (store: currentStore, tags: tags);
  }
  String? chosen;
  var chosenIndex = -1;
  var chosenLength = -1;
  var chosenRemainder = '';
  for (var i = 0; i < tags.length; i++) {
    final match = chooseGuardedStore(
      tags[i],
      knownStores: knownStores,
      dictionaryKeys: dictionaryKeys,
      allowEmptyRemainder: true,
    );
    if (match == null) continue;
    final length = foldStoreText(match.configuredName).length;
    if (length <= chosenLength) continue;
    chosen = match.configuredName;
    chosenIndex = i;
    chosenLength = length;
    chosenRemainder = storeTagRemainder(tags[i], match);
  }
  if (chosen == null) return (store: currentStore, tags: tags);
  final remaining = [...tags];
  if (chosenRemainder.isEmpty) {
    remaining.removeAt(chosenIndex);
  } else {
    remaining[chosenIndex] = chosenRemainder;
  }
  return (store: chosen, tags: remaining);
}

/// A cloud aisle change should bring the row back into view when this add is
/// still the one the shopper is watching, and the list is grouped by category.
bool shouldFollowCategoryMove({
  required bool groupedByCategory,
  required bool armed,
  required String fromCategory,
  required String toCategory,
}) {
  if (!groupedByCategory || !armed) return false;
  return fromCategory.trim().toLowerCase() != toCategory.trim().toLowerCase();
}

List<String> _tagsOutsideTitle(List<String> tags, String title) {
  final hay = title.toLowerCase();
  return [
    for (final tag in tags)
      if (!_titleContainsTag(hay, tag)) tag,
  ];
}

bool _titleContainsTag(String haystack, String tag) {
  final needle = tag.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  if (needle.isEmpty) return true;
  final body = needle.split(' ').map(RegExp.escape).join(r'\s+');
  return RegExp('\\b$body\\b').hasMatch(haystack);
}

List<String> _mergeTags(List<String> existing, List<String> extracted) {
  final merged = <String>[];
  final seen = <String>{};
  for (final tag in [...existing, ...extracted]) {
    final clean = tag.trim();
    if (clean.isEmpty) continue;
    if (seen.add(clean.toLowerCase())) merged.add(clean);
  }
  return merged;
}
