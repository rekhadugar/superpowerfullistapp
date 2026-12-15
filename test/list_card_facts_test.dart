import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/list_card_facts.dart';
import 'package:listicle_v2/models/list_item.dart';

void main() {
  test('checking an item off keeps it in the total', () {
    expect(ListCountChange.checkedOff.active, -1);
    expect(ListCountChange.checkedOff.total, 0);
    expect(ListCountChange.reopened.total, 0);
    expect(ListCountChange.created.total, 1);
  });

  test('deleting removes the item from the total, and restoring a deleted item puts it back', () {
    final removed = ListCountChange.deleted(wasActive: false, wasDeleted: false);
    expect(removed.active, 0);
    expect(removed.total, -1);

    final alreadyGone = ListCountChange.deleted(wasActive: false, wasDeleted: true);
    expect(alreadyGone.active, 0);
    expect(alreadyGone.total, 0);

    final restored = ListCountChange.broughtBack(wasDeleted: true, wasInactive: true);
    expect(restored.active, 1);
    expect(restored.total, 1);

    final reopened = ListCountChange.broughtBack(wasDeleted: false, wasInactive: true);
    expect(reopened.active, 1);
    expect(reopened.total, 0);
  });

  test('a copy of a checked item raises the total and not the active count', () {
    final change = ListCountChange.copied(wasDeleted: false, wasCompleted: true);
    expect(change.active, 0);
    expect(change.total, 1);
    expect(ListCountChange.copied(wasDeleted: true, wasCompleted: false).total, 0);
  });

  test('inventory counts items that are still on the list', () {
    final counts = ListInventory.fromItems([
      ListItem(id: '1', title: 'Milk'),
      ListItem(id: '2', title: 'Eggs', isCompleted: true),
      ListItem(id: '3', title: 'Bread', isDeleted: true),
    ]);
    expect(counts.active, 1);
    expect(counts.total, 2);
  });

  test('the card line keeps a known count and dates the list change', () {
    expect(listCardCounts(active: 3, total: -1), '3 active');
    expect(listCardCounts(active: 3, total: 12), '3 active · 12 total');
    expect(listCardRatio(active: 3, total: 12), '3 / 12');
    expect(listCardRatio(active: -1, total: 12), '');
    expect(
      listUpdatedLabel(DateTime(2026, 12, 9, 12), DateTime(2026, 12, 9, 12)),
      'Updated Dec 9',
    );
    expect(
      listUpdatedLabel(DateTime(2024, 1, 2), DateTime(2026, 12, 9)),
      'Updated Jan 2, 2024',
    );
  });
}
