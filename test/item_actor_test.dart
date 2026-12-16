import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/services/item_actor.dart';

void main() {
  test('an item write stays unchanged when nobody is signed in', () {
    expect(withItemActor({'title': 'Milk', 'isDeleted': true}), {
      'title': 'Milk',
      'isDeleted': true,
    });
  });
}
