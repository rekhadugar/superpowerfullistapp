import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/list_read_path.dart';
import 'package:listicle_v2/providers/list_provider.dart';
import 'package:listicle_v2/services/active_item_count.dart';

void main() {
  test('All Shopping drops the open-list listener unless an edit is open', () {
    expect(keepOpenListListener(allShoppingOpen: false, editing: false), isTrue);
    expect(keepOpenListListener(allShoppingOpen: true, editing: false), isFalse);
    expect(keepOpenListListener(allShoppingOpen: true, editing: true), isTrue);
  });

  test('a stored count is left alone and a missing count is seeded', () {
    expect(needsStoredCountSeed(storedActive: 3, storedTotal: 5), isFalse);
    expect(needsStoredCountSeed(storedActive: -1, storedTotal: 5), isTrue);
    expect(needsStoredCountSeed(storedActive: 3, storedTotal: -1), isTrue);
  });

  test('an item change and its count change are one field set', () {
    final fields = ActiveItemCount.fields(1, totalDelta: 1);
    expect(fields.keys, containsAll(['activeItemCount', 'totalItemCount']));
    expect(ActiveItemCount.fields(0), isEmpty);
  });

  test('releasing the open list clears its item listener', () {
    final lists = ListProvider();
    expect(lists.isListeningToItems, isFalse);
    lists.releaseOpenList();
    expect(lists.isListeningToItems, isFalse);
  });
}
