import '../models/list_item.dart';
import 'canonical_aisles.dart';
import 'dictionary_key.dart';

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

ListItem applyCloudResult(ListItem item, CloudCategoryResult result) {
  final clean = result.cleanTitle?.trim() ?? '';
  final nextTitle = clean.isNotEmpty ? clean : item.title;
  return item.copyWith(
    title: nextTitle,
    category: result.category,
    attributeRows: _mergeTags(item.attributeRows, result.extractedTags),
    categorizationSource: 'cloud_llm',
  );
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
