import '../models/list_item.dart';
import 'sort_mode_engine.dart';

/// One item whose section or fractional rank changed because of a drop.
class ItemOrderUpdate {
  final String id;
  final String category;
  final String type;
  final double categoryOrder;
  final double typeOrder;
  final double globalCustomOrder;

  const ItemOrderUpdate({
    required this.id,
    required this.category,
    required this.type,
    required this.categoryOrder,
    required this.typeOrder,
    required this.globalCustomOrder,
  });
}

/// [newIndex] is the index Flutter passes to `onReorderItem`: the insert index
/// after the dragged row has been removed.
///
/// Returns null when the mode does not allow dragging. Returns an empty list
/// when the drop does not change any stored rank.
List<ItemOrderUpdate>? planDisplayReorder({
  required List<dynamic> displayList,
  required int oldIndex,
  required int newIndex,
  required SortMode mode,
}) {
  if (mode == SortMode.az || mode == SortMode.za) return null;
  if (oldIndex == newIndex) return const [];
  if (oldIndex < 0 || oldIndex >= displayList.length) return const [];
  if (newIndex < 0 || newIndex >= displayList.length) return const [];

  final dragged = displayList[oldIndex];
  if (dragged is! ListItem) return const [];

  final virtual = List<dynamic>.of(displayList);
  virtual.removeAt(oldIndex);
  virtual.insert(newIndex, dragged);

  var newCategory = dragged.category;
  var newType = dragged.type;

  if (mode == SortMode.categories || mode == SortMode.types) {
    final above = newIndex > 0 ? virtual[newIndex - 1] : null;
    final below = newIndex < virtual.length - 1 ? virtual[newIndex + 1] : null;
    final section = _sectionName(above, mode) ?? _sectionName(below, mode);
    if (section != null) {
      if (mode == SortMode.categories) newCategory = section;
      if (mode == SortMode.types) newType = section;
    }
  }

  final sectionItems = <ListItem>[];
  for (final node in virtual) {
    if (node is! ListItem) continue;
    if (mode == SortMode.customFlat || _itemSection(node, dragged, newCategory, newType, mode) == _targetSection(mode, newCategory, newType)) {
      sectionItems.add(node);
    }
  }

  final draggedPos = sectionItems.indexWhere((item) => item.id == dragged.id);
  if (draggedPos == -1) return const [];

  final prev = draggedPos > 0 ? sectionItems[draggedPos - 1] : null;
  final next = draggedPos < sectionItems.length - 1 ? sectionItems[draggedPos + 1] : null;
  final midpoint = _midpoint(prev, next, mode);

  if (midpoint != null && _fits(midpoint, prev, next, mode)) {
    final update = _updateFor(dragged, mode, midpoint, newCategory, newType);
    if (_isUnchanged(dragged, update)) return const [];
    return [update];
  }

  final updates = <ItemOrderUpdate>[];
  for (var i = 0; i < sectionItems.length; i++) {
    final item = sectionItems[i];
    final order = (i + 1) * 100.0;
    final isDragged = item.id == dragged.id;
    final update = _updateFor(
      item,
      mode,
      order,
      isDragged ? newCategory : item.category,
      isDragged ? newType : item.type,
    );
    if (!_isUnchanged(item, update)) updates.add(update);
  }
  return updates;
}

/// Repairs ranks that are tied or reversed so a later drag has a real gap to land in.
/// Returns null when every rank is already strictly increasing inside its group.
List<ListItem>? normalizeItemOrders(List<ListItem> items) {
  if (items.length < 2) return null;
  final next = List<ListItem>.from(items);
  var changed = false;
  changed |= _rebalance(next, groupOf: (item) => item.category, read: (item) => item.categoryOrder, write: (item, order) => item.copyWith(categoryOrder: order));
  changed |= _rebalance(next, groupOf: (item) => item.type, read: (item) => item.typeOrder, write: (item, order) => item.copyWith(typeOrder: order));
  changed |= _rebalance(next, groupOf: (_) => '', read: (item) => item.globalCustomOrder, write: (item, order) => item.copyWith(globalCustomOrder: order));
  return changed ? next : null;
}

/// Reorders the scoped subset inside the slots it already occupies.
/// [newIndex] uses the `onReorderItem` contract against the filtered subset.
/// Returns the same list instance when the drop is a no-op.
List<T> reorderScoped<T>(List<T> items, bool Function(T item) inScope, int oldIndex, int newIndex) {
  final slots = <int>[];
  for (var i = 0; i < items.length; i++) {
    if (inScope(items[i])) slots.add(i);
  }
  if (oldIndex < 0 || oldIndex >= slots.length) return items;
  if (newIndex < 0 || newIndex >= slots.length) return items;
  if (oldIndex == newIndex) return items;

  final scoped = slots.map((index) => items[index]).toList();
  final moved = scoped.removeAt(oldIndex);
  scoped.insert(newIndex, moved);

  final next = List<T>.from(items);
  for (var i = 0; i < slots.length; i++) {
    next[slots[i]] = scoped[i];
  }
  return next;
}

String? _sectionName(dynamic node, SortMode mode) {
  if (node is String) return node;
  if (node is ListItem) {
    return mode == SortMode.categories ? node.category : node.type;
  }
  return null;
}

String _itemSection(ListItem item, ListItem dragged, String newCategory, String newType, SortMode mode) {
  if (identical(item, dragged)) return _targetSection(mode, newCategory, newType);
  return mode == SortMode.categories ? item.category : item.type;
}

String _targetSection(SortMode mode, String category, String type) {
  if (mode == SortMode.categories) return category;
  if (mode == SortMode.types) return type;
  return '';
}

double _read(ListItem item, SortMode mode) {
  if (mode == SortMode.categories) return item.categoryOrder;
  if (mode == SortMode.types) return item.typeOrder;
  return item.globalCustomOrder;
}

double? _midpoint(ListItem? prev, ListItem? next, SortMode mode) {
  if (prev != null && next != null) return (_read(prev, mode) + _read(next, mode)) / 2.0;
  if (prev != null) return _read(prev, mode) + 100.0;
  if (next != null) return _read(next, mode) / 2.0;
  return 100.0;
}

bool _fits(double order, ListItem? prev, ListItem? next, SortMode mode) {
  if (prev != null && order <= _read(prev, mode)) return false;
  if (next != null && order >= _read(next, mode)) return false;
  return true;
}

ItemOrderUpdate _updateFor(ListItem item, SortMode mode, double order, String category, String type) {
  return ItemOrderUpdate(
    id: item.id,
    category: category,
    type: type,
    categoryOrder: mode == SortMode.categories ? order : item.categoryOrder,
    typeOrder: mode == SortMode.types ? order : item.typeOrder,
    globalCustomOrder: mode == SortMode.customFlat ? order : item.globalCustomOrder,
  );
}

bool _isUnchanged(ListItem item, ItemOrderUpdate update) {
  return item.category == update.category &&
      item.type == update.type &&
      item.categoryOrder == update.categoryOrder &&
      item.typeOrder == update.typeOrder &&
      item.globalCustomOrder == update.globalCustomOrder;
}

bool _rebalance(
  List<ListItem> items, {
  required String Function(ListItem item) groupOf,
  required double Function(ListItem item) read,
  required ListItem Function(ListItem item, double order) write,
}) {
  final groups = <String, List<int>>{};
  for (var i = 0; i < items.length; i++) {
    groups.putIfAbsent(groupOf(items[i]), () => []).add(i);
  }

  var changed = false;
  for (final indexes in groups.values) {
    indexes.sort((a, b) {
      final byOrder = read(items[a]).compareTo(read(items[b]));
      if (byOrder != 0) return byOrder;
      final byTitle = items[a].title.toLowerCase().compareTo(items[b].title.toLowerCase());
      if (byTitle != 0) return byTitle;
      return items[a].id.compareTo(items[b].id);
    });

    var broken = false;
    for (var i = 1; i < indexes.length; i++) {
      if (read(items[indexes[i]]) <= read(items[indexes[i - 1]])) {
        broken = true;
        break;
      }
    }
    if (!broken) continue;

    for (var i = 0; i < indexes.length; i++) {
      final order = (i + 1) * 100.0;
      final at = indexes[i];
      if (read(items[at]) != order) {
        items[at] = write(items[at], order);
        changed = true;
      }
    }
  }
  return changed;
}
