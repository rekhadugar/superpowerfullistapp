import '../models/list_item.dart';
import 'item_variant.dart';

enum ItemReuseKind { flash, reactivate, create }

class ItemReuseDecision {
  final ItemReuseKind kind;
  final ListItem? item;

  const ItemReuseDecision(this.kind, [this.item]);
}

/// An active match is flashed. A checked match is reactivated. Otherwise the
/// name is new. Deleted rows are ignored. The active match wins when an older
/// duplicate is still checked.
ItemReuseDecision decideItemReuse({
  required List<ListItem> items,
  required String title,
  required String category,
  required String store,
  required List<String> tags,
}) {
  final key = itemVariantKey(title: title, category: category, store: store, tags: tags);
  ListItem? active;
  ListItem? completed;

  for (final item in items) {
    if (item.isDeleted) continue;
    final itemKey = itemVariantKey(
      title: item.title,
      category: item.category,
      store: item.type,
      tags: item.attributeRows,
    );
    if (itemKey != key) continue;
    if (!item.isCompleted) {
      active ??= item;
      continue;
    }
    if (completed == null || _isLater(item, completed)) {
      completed = item;
    }
  }

  if (active != null) return ItemReuseDecision(ItemReuseKind.flash, active);
  if (completed != null) return ItemReuseDecision(ItemReuseKind.reactivate, completed);
  return const ItemReuseDecision(ItemReuseKind.create);
}

bool _isLater(ListItem candidate, ListItem current) {
  final candidateAt = candidate.completedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  final currentAt = current.completedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  return candidateAt.isAfter(currentAt);
}
