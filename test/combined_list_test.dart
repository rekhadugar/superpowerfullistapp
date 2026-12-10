import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/combined_list.dart';
import 'package:listicle_v2/engine/item_reuse.dart';
import 'package:listicle_v2/models/list_item.dart';
import 'package:listicle_v2/models/macro_list.dart';

MacroList _list({
  required String id,
  required String name,
  int active = 0,
  int total = 0,
  DateTime? updated,
}) {
  final created = DateTime(2026, 1, 1);
  return MacroList(
    id: id,
    name: name,
    typeId: 'sys_shopping',
    createdAt: created,
    updatedAt: updated,
    editors: const ['u'],
    ownerId: 'u',
    activeItemCount: active,
    totalItemCount: total,
    editorProfiles: const {},
  );
}

SourcedListItem _item({
  required String id,
  required String listId,
  required String listName,
  required String category,
  bool completed = false,
  double order = 0,
}) {
  return SourcedListItem(
    item: ListItem(
      id: id,
      title: id,
      category: category,
      categoryOrder: order,
      isCompleted: completed,
    ),
    listId: listId,
    listName: listName,
  );
}

void main() {
  test('All is hidden until a section has two lists', () {
    expect(showsCombinedList(0), isFalse);
    expect(showsCombinedList(1), isFalse);
    expect(showsCombinedList(2), isTrue);
  });

  test('a type combined list is named All plus the type', () {
    expect(combinedListTitle('Shopping'), 'All Shopping');
    expect(combinedListTitle('Movies & TV'), 'All Movies & TV');
    expect(combinedListTitle(' All Movies '), 'All Movies');
    expect(combinedListTitle(''), 'All');
  });

  test('counts add up, and an unknown count stays unknown', () {
    final known = combinedCounts([
      _list(id: 'a', name: 'A', active: 2, total: 4),
      _list(id: 'b', name: 'B', active: 3, total: 5),
    ]);
    expect(known.active, 5);
    expect(known.total, 9);

    final unknown = combinedCounts([
      _list(id: 'a', name: 'A', active: 2, total: -1),
    ]);
    expect(unknown.active, 2);
    expect(unknown.total, -1);
  });

  test('the newest list change is the card date', () {
    final older = DateTime(2026, 3, 1);
    final newer = DateTime(2026, 6, 2);
    expect(
      latestListUpdate([
        _list(id: 'a', name: 'A', updated: older),
        _list(id: 'b', name: 'B', updated: newer),
      ]),
      newer,
    );
  });

  test('active items group by aisle and name their list', () {
    final sections = combinedSections(
      [
        _item(id: 'Milk', listId: 'a', listName: 'Groceries', category: 'Dairy', order: 2),
        _item(id: 'Kale', listId: 'b', listName: 'Party', category: 'Produce', order: 1),
        _item(id: 'Done', listId: 'a', listName: 'Groceries', category: 'Dairy', completed: true),
      ],
      groupOrder: const ['Produce', 'Dairy'],
    );

    expect(sections.map((section) => section.title), ['Produce', 'Dairy']);
    expect(sections.first.items.single.listName, 'Party');
    expect(sections.last.items.single.item.title, 'Milk');
  });

  test('quick add offers the last list used, then the first list', () {
    expect(defaultAddList(const ['a', 'b', 'c'], 'b'), 'b');
    expect(defaultAddList(const ['a', 'b'], 'gone'), 'a');
    expect(defaultAddList(const ['a'], null), 'a');
    expect(defaultAddList(const [], 'a'), isNull);
  });

  test('quick add flashes, reopens, or creates on the destination list', () {
    final existing = [
      _item(id: 'Milk', listId: 'a', listName: 'A', category: 'Dairy', order: 200).item,
      _item(id: 'Bread', listId: 'a', listName: 'A', category: 'Bakery', order: 50, completed: true).item,
    ];

    final flash = planCombinedAdd(
      existing: existing,
      newId: 'new',
      title: 'Milk',
      category: 'Dairy',
      store: 'Any',
      tags: const [],
      quantity: 1,
      unit: 'pcs',
    );
    expect(flash.kind, ItemReuseKind.flash);
    expect(flash.item.id, 'Milk');

    final reopened = planCombinedAdd(
      existing: existing,
      newId: 'new',
      title: 'Bread',
      category: 'Bakery',
      store: 'Any',
      tags: const [],
      quantity: 1,
      unit: 'pcs',
    );
    expect(reopened.kind, ItemReuseKind.reactivate);
    expect(reopened.item.id, 'Bread');
    expect(reopened.item.isCompleted, isFalse);

    final created = planCombinedAdd(
      existing: existing,
      newId: 'eggs',
      title: 'Eggs',
      category: 'Dairy',
      store: 'Any',
      tags: const ['large'],
      quantity: 12,
      unit: 'pcs',
    );
    expect(created.kind, ItemReuseKind.create);
    expect(created.item.id, 'eggs');
    expect(created.item.categoryOrder, 300);
    expect(created.item.attributeRows, ['large']);
  });
}
