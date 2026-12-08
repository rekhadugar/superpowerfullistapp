import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/pending_items.dart';
import 'package:listicle_v2/models/list_item.dart';

ListItem _item(String id) => ListItem(id: id, title: id);

void main() {
  test('a pending add stays in the list when the snapshot has not caught up', () {
    final visible = retainPendingItems(
      incoming: [_item('old')],
      local: [_item('old'), _item('new')],
      pendingIds: {'new'},
    );

    expect(visible.map((item) => item.id), ['old', 'new']);
  });

  test('a confirmed item is not duplicated once the snapshot includes it', () {
    final visible = retainPendingItems(
      incoming: [_item('new')],
      local: [_item('new')],
      pendingIds: {},
    );

    expect(visible.map((item) => item.id), ['new']);
  });
}
