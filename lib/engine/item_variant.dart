/// Identity of one item variant: name, category, store, and tags.
String itemVariantKey({
  required String title,
  required String category,
  required String store,
  required List<String> tags,
}) {
  final sortedTags = List<String>.from(tags)..sort();
  final safeCategory = category.trim().isEmpty ? 'Everything Else' : category.trim();
  final safeStore = store.trim().isEmpty ? 'Any' : store.trim();
  return '${title.toLowerCase().trim()}|$safeCategory|$safeStore|${sortedTags.join(",")}';
}
