import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/lists_tab_destination.dart';
import 'package:listicle_v2/widgets/app_back_button.dart';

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

  test('the open list leaves to the right as the selection page enters from the left', () {
    expect(ListPickerSlide.listOffset(0), Offset.zero);
    expect(ListPickerSlide.selectionOffset(0), const Offset(-1, 0));
    expect(ListPickerSlide.listOffset(0.5), const Offset(0.5, 0));
    expect(ListPickerSlide.selectionOffset(0.5), const Offset(-0.5, 0));
    expect(ListPickerSlide.listOffset(1), const Offset(1, 0));
    expect(ListPickerSlide.selectionOffset(1), Offset.zero);
  });

  testWidgets('every back control uses the left chevron', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AppBackButton(onPressed: () => taps++)),
    ));
    expect(find.byIcon(AppBackButton.icon), findsOneWidget);
    expect(AppBackButton.icon, Icons.chevron_left);
    await tester.tap(find.byIcon(AppBackButton.icon));
    expect(taps, 1);
  });
}
