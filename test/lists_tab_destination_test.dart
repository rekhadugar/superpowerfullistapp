import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/lists_tab_destination.dart';

void main() {
  test('the Lists tab flips between the open list and the selection page', () {
    expect(
      ListsTabDestination.afterListsTap(onListsTab: true, pickerOpen: false).pickerOpen,
      isTrue,
    );
    expect(
      ListsTabDestination.afterListsTap(onListsTab: true, pickerOpen: true).pickerOpen,
      isFalse,
    );
    expect(
      ListsTabDestination.afterListsTap(onListsTab: false, pickerOpen: true).pickerOpen,
      isFalse,
    );
  });
}
