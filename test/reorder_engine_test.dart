import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/reorder_engine.dart';
import 'package:listicle_v2/engine/sort_mode_engine.dart';
import 'package:listicle_v2/models/list_item.dart';

ListItem _item(String id, String title, {String category = 'Produce', String type = 'Costco', double categoryOrder = 0, double typeOrder = 0, double globalCustomOrder = 0}) {
  return ListItem(
    id: id,
    title: title,
    category: category,
    type: type,
    categoryOrder: categoryOrder,
    typeOrder: typeOrder,
    globalCustomOrder: globalCustomOrder,
  );
}

void main() {
  test('moving down inside a section keeps the item there at the drop rank', () {
    final apple = _item('a', 'Apple', categoryOrder: 100);
    final banana = _item('b', 'Banana', categoryOrder: 200);
    final display = ['Produce', apple, banana, 'Dairy', _item('m', 'Milk', category: 'Dairy', categoryOrder: 100)];

    final updates = planDisplayReorder(displayList: display, oldIndex: 1, newIndex: 2, mode: SortMode.categories);

    expect(updates, hasLength(1));
    expect(updates!.single.id, 'a');
    expect(updates.single.category, 'Produce');
    expect(updates.single.categoryOrder, 300);
  });

  test('dropping into another section joins that section and stays between its neighbors', () {
    final apple = _item('a', 'Apple', categoryOrder: 100);
    final banana = _item('b', 'Banana', categoryOrder: 200);
    final milk = _item('m', 'Milk', category: 'Dairy', categoryOrder: 100);
    final display = ['Produce', apple, banana, 'Dairy', milk];

    final updates = planDisplayReorder(displayList: display, oldIndex: 1, newIndex: 3, mode: SortMode.categories);

    expect(updates, hasLength(1));
    expect(updates!.single.id, 'a');
    expect(updates.single.category, 'Dairy');
    expect(updates.single.categoryOrder, 50);
  });

  test('tied ranks are respaced so the dropped order sticks', () {
    final apple = _item('a', 'Apple', categoryOrder: 0);
    final banana = _item('b', 'Banana', categoryOrder: 0);
    final display = ['Produce', apple, banana];

    final updates = planDisplayReorder(displayList: display, oldIndex: 2, newIndex: 1, mode: SortMode.categories);

    expect(updates!.map((update) => update.id), ['b', 'a']);
    expect(updates.map((update) => update.categoryOrder), [100, 200]);
    expect(updates.every((update) => update.category == 'Produce'), isTrue);
  });

  test('alphabetical mode ignores drags', () {
    final apple = _item('a', 'Apple');
    final banana = _item('b', 'Banana');
    expect(
      planDisplayReorder(displayList: [apple, banana], oldIndex: 0, newIndex: 1, mode: SortMode.az),
      isNull,
    );
  });

  test('custom layout reorders by the global rank and leaves the section alone', () {
    final apple = _item('a', 'Apple', globalCustomOrder: 100);
    final banana = _item('b', 'Banana', globalCustomOrder: 200);
    final milk = _item('m', 'Milk', category: 'Dairy', globalCustomOrder: 300);

    final updates = planDisplayReorder(displayList: [apple, banana, milk], oldIndex: 2, newIndex: 0, mode: SortMode.customFlat);

    expect(updates, hasLength(1));
    expect(updates!.single.id, 'm');
    expect(updates.single.category, 'Dairy');
    expect(updates.single.globalCustomOrder, 50);
  });

  test('normalize spaces only the groups whose ranks are tied', () {
    final items = [
      _item('a', 'Apple', categoryOrder: 0, typeOrder: 100, globalCustomOrder: 100),
      _item('b', 'Banana', categoryOrder: 0, typeOrder: 200, globalCustomOrder: 200),
    ];

    final normalized = normalizeItemOrders(items);

    expect(normalized, isNotNull);
    expect(normalized!.firstWhere((item) => item.id == 'a').categoryOrder, 100);
    expect(normalized.firstWhere((item) => item.id == 'b').categoryOrder, 200);
    expect(normalized.firstWhere((item) => item.id == 'a').typeOrder, 100);
  });

  test('list reorder moves one type without pulling other types along', () {
    final next = reorderScoped<String>(
      ['Shop A', 'Tasks', 'Shop B'],
      (name) => name.startsWith('Shop'),
      0,
      1,
    );

    expect(next, ['Shop B', 'Tasks', 'Shop A']);
  });
}
