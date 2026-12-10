import '../models/list_item.dart';
import '../models/macro_list.dart';

/// The selection card and the title for every list of one type.
/// `Shopping` becomes `All Shopping`. A name that already starts with All stays.
String combinedListTitle(String typeName) {
  final name = typeName.trim();
  if (name.isEmpty) return 'All';
  if (name.toLowerCase().startsWith('all ')) return name;
  return 'All $name';
}

class CombinedCounts {
  final int active;
  final int total;

  const CombinedCounts({required this.active, required this.total});
}

/// Sums stored counts. A list that has never stored a count leaves that side unknown.
CombinedCounts combinedCounts(Iterable<MacroList> lists) {
  final activeValues = lists.map((list) => list.activeItemCount);
  final totalValues = lists.map((list) => list.totalItemCount);
  return CombinedCounts(active: _sumKnown(activeValues), total: _sumKnown(totalValues));
}

int _sumKnown(Iterable<int> values) {
  final list = values.toList();
  if (list.isEmpty || list.any((value) => value < 0)) return -1;
  return list.fold(0, (sum, value) => sum + value);
}

/// The newest change among the lists themselves.
DateTime? latestListUpdate(Iterable<MacroList> lists) {
  DateTime? latest;
  for (final list in lists) {
    final updated = list.updatedAt ?? list.createdAt;
    if (latest == null || updated.isAfter(latest)) latest = updated;
  }
  return latest;
}

/// One item plus the list it is saved on.
class SourcedListItem {
  final ListItem item;
  final String listId;
  final String listName;

  const SourcedListItem({
    required this.item,
    required this.listId,
    required this.listName,
  });
}

class CombinedSection {
  final String title;
  final List<SourcedListItem> items;

  const CombinedSection({required this.title, required this.items});
}

/// Active items grouped the way one list groups by its second axis.
/// Deleted and checked items are left out. Unknown groups follow [groupOrder], then name.
List<CombinedSection> combinedSections(
  Iterable<SourcedListItem> items, {
  List<String> groupOrder = const [],
}) {
  final active = items.where((row) => !row.item.isDeleted && !row.item.isCompleted).toList();
  final grouped = <String, List<SourcedListItem>>{};
  for (final row in active) {
    var key = row.item.category.trim();
    if (key.isEmpty || key == 'Uncategorized') key = 'Everything Else';
    grouped.putIfAbsent(key, () => []).add(row);
  }

  final keys = grouped.keys.toList();
  keys.sort((a, b) {
    var indexA = groupOrder.indexOf(a);
    var indexB = groupOrder.indexOf(b);
    if (indexA == -1) indexA = 999999;
    if (indexB == -1) indexB = 999999;
    if (indexA == indexB) return a.compareTo(b);
    return indexA.compareTo(indexB);
  });

  return [
    for (final key in keys)
      CombinedSection(
        title: key,
        items: [...grouped[key]!]..sort((a, b) {
            final order = a.item.categoryOrder.compareTo(b.item.categoryOrder);
            if (order != 0) return order;
            return a.item.title.toLowerCase().compareTo(b.item.title.toLowerCase());
          }),
      ),
  ];
}
