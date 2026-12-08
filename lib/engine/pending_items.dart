import '../models/list_item.dart';

/// Keeps locally added items on screen until Firestore's snapshot includes them.
List<ListItem> retainPendingItems({
  required List<ListItem> incoming,
  required List<ListItem> local,
  required Set<String> pendingIds,
}) {
  if (pendingIds.isEmpty) return incoming;

  final merged = List<ListItem>.from(incoming);
  final known = incoming.map((item) => item.id).toSet();
  for (final item in local) {
    if (pendingIds.contains(item.id) && known.add(item.id)) {
      merged.add(item);
    }
  }
  return merged;
}
