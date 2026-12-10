import '../models/completion_event.dart';
import '../models/list_item.dart';
import '../models/macro_list.dart';
import 'canonical_aisles.dart';
import 'completion_history.dart';
import 'item_reuse.dart';

/// The All card is useful only when the section has more than one list.
bool showsCombinedList(int listCount) => listCount > 1;

/// All Shopping can start a trip. Another type's combined view cannot.
bool showsShopThis(String? typeId) => typeId == shoppingTypeId;

/// The list a quick add uses. [lastUsedId] wins while it is still a member.
/// Otherwise the first member, which the caller passes in list order.
String? defaultAddList(List<String> memberIds, String? lastUsedId) {
  if (memberIds.isEmpty) return null;
  if (lastUsedId != null && memberIds.contains(lastUsedId)) return lastUsedId;
  return memberIds.first;
}

/// What a quick add does on one destination list.
class CombinedAddPlan {
  final ItemReuseKind kind;
  final ListItem item;

  const CombinedAddPlan({required this.kind, required this.item});
}

/// Flash an item already on that list, reopen a checked match, or create one
/// after the highest rank already stored for its store and category.
CombinedAddPlan planCombinedAdd({
  required List<ListItem> existing,
  required String newId,
  required String title,
  required String category,
  required String store,
  required List<String> tags,
  required double quantity,
  required String unit,
  String? categorizationSource,
}) {
  final sortedTags = List<String>.from(tags)..sort();
  final decision = decideItemReuse(
    items: existing,
    title: title,
    category: category,
    store: store,
    tags: sortedTags,
  );
  if (decision.kind != ItemReuseKind.create && decision.item != null) {
    final item = decision.kind == ItemReuseKind.reactivate
        ? decision.item!.copyWith(
            isCompleted: false,
            isDeleted: false,
            clearCompletedAt: true,
            completionLog: const [],
          )
        : decision.item!;
    return CombinedAddPlan(kind: decision.kind, item: item);
  }

  var maxCategory = 0.0;
  var maxStore = 0.0;
  var maxGlobal = 0.0;
  for (final item in existing) {
    if (item.category == category && item.categoryOrder > maxCategory) maxCategory = item.categoryOrder;
    if (item.type == store && item.typeOrder > maxStore) maxStore = item.typeOrder;
    if (item.globalCustomOrder > maxGlobal) maxGlobal = item.globalCustomOrder;
  }

  return CombinedAddPlan(
    kind: ItemReuseKind.create,
    item: ListItem(
      id: newId,
      title: title,
      attributeRows: sortedTags,
      type: store,
      category: category,
      quantity: quantity,
      unit: unit,
      categorizationSource: categorizationSource,
      categoryOrder: maxCategory + 100.0,
      typeOrder: maxStore + 100.0,
      globalCustomOrder: maxGlobal + 100.0,
    ),
  );
}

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

/// One recent row plus the list it is saved on.
class SourcedHistoryEntry {
  final CheckedHistoryEntry entry;
  final String listId;
  final String listName;

  const SourcedHistoryEntry({
    required this.entry,
    required this.listId,
    required this.listName,
  });
}

/// Recent items from every list of one type, newest check-off first.
/// Active items are left out. Headers match a single list's recent page.
List<dynamic> combinedRecentDisplay(Iterable<SourcedListItem> rows, DateTime now) {
  final dated = <SourcedHistoryEntry>[];
  for (final row in rows) {
    final entry = latestCheckedEntry(row.item);
    if (entry == null) continue;
    dated.add(SourcedHistoryEntry(entry: entry, listId: row.listId, listName: row.listName));
  }
  dated.sort((a, b) => b.entry.event.completedAt.compareTo(a.entry.event.completedAt));

  final display = <dynamic>[];
  String? header;
  for (final row in dated) {
    final title = completionHeader(row.entry.event.completedAt, now);
    if (title != header) {
      display.add(title);
      header = title;
    }
    display.add(row);
  }
  return display;
}

/// A removed recent line, kept so undo can write it back to [listId].
class CombinedHistoryRemoval {
  final String listId;
  final HistoryLineRemoval removal;

  const CombinedHistoryRemoval(this.listId, this.removal);
}
