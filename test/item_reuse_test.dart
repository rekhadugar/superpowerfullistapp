import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/item_reuse.dart';
import 'package:listicle_v2/models/list_item.dart';

ListItem _item({
  required String id,
  required String title,
  String category = 'Dairy',
  String store = 'Costco',
  List<String> tags = const [],
  bool completed = false,
  bool deleted = false,
  DateTime? completedAt,
}) {
  return ListItem(
    id: id,
    title: title,
    category: category,
    type: store,
    attributeRows: tags,
    isCompleted: completed,
    isDeleted: deleted,
    completedAt: completedAt,
  );
}

void main() {
  test('an active match is flashed and a checked duplicate is left alone', () {
    final active = _item(id: 'open', title: 'Milk');
    final checked = _item(
      id: 'done',
      title: 'Milk',
      completed: true,
      completedAt: DateTime(2026, 12, 1),
    );

    final decision = decideItemReuse(
      items: [checked, active],
      title: 'milk',
      category: 'Dairy',
      store: 'Costco',
      tags: const [],
    );

    expect(decision.kind, ItemReuseKind.flash);
    expect(decision.item?.id, 'open');
  });

  test('a checked match is reactivated, using the latest check when duplicates exist', () {
    final older = _item(
      id: 'older',
      title: 'Milk',
      completed: true,
      completedAt: DateTime(2026, 12, 1),
    );
    final newer = _item(
      id: 'newer',
      title: 'Milk',
      completed: true,
      completedAt: DateTime(2026, 12, 8),
    );

    final decision = decideItemReuse(
      items: [older, newer],
      title: 'Milk',
      category: 'Dairy',
      store: 'Costco',
      tags: const ['organic'],
    );

    expect(decision.kind, ItemReuseKind.create);

    final tagged = decideItemReuse(
      items: [
        older.copyWith(attributeRows: const ['organic']),
        newer.copyWith(attributeRows: const ['organic']),
      ],
      title: 'Milk',
      category: 'Dairy',
      store: 'Costco',
      tags: const ['organic'],
    );

    expect(tagged.kind, ItemReuseKind.reactivate);
    expect(tagged.item?.id, 'newer');
  });

  test('a different store is a different item, and a deleted row is ignored', () {
    final deleted = _item(id: 'gone', title: 'Milk', deleted: true);
    final otherStore = _item(id: 'target', title: 'Milk', store: 'Target');

    final decision = decideItemReuse(
      items: [deleted, otherStore],
      title: 'Milk',
      category: 'Dairy',
      store: 'Costco',
      tags: const [],
    );

    expect(decision.kind, ItemReuseKind.create);
  });
}
