import '../models/list_item.dart';
import 'canonical_aisles.dart';
import 'dictionary_key.dart';
import 'item_parser.dart';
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
    _mergeTags(item.attributeRows, result.extractedTags),
    item.type,
    knownStores,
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
