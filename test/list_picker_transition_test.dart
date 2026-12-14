import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/list_picker_transition.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:listicle_v2/widgets/list_picker_motion.dart';

void main() {
  test('a missing Lists transition stays on the side slide', () {
    expect(listPickerTransitionFromStored(null), ListPickerTransition.slide);
    expect(listPickerTransitionFromStored('nope'), ListPickerTransition.slide);
    expect(listPickerTransitionFromStored('slide'), ListPickerTransition.slide);
    expect(listPickerTransitionFromStored('slide_up'), ListPickerTransition.slideUp);
    expect(listPickerTransitionFromStored('slide_down'), ListPickerTransition.slideDown);
    expect(listPickerTransitionFromStored('flip'), ListPickerTransition.flip);
    expect(listPickerTransitionFromStored('zoom_in'), ListPickerTransition.zoomIn);
    expect(listPickerTransitionFromStored('zoom_out'), ListPickerTransition.zoomOut);
    expect(listPickerTransitionFromStored('card_zoom'), ListPickerTransition.cardZoom);

    for (final choice in ListPickerTransition.values) {
      expect(
        listPickerTransitionFromStored(listPickerTransitionStorageValue(choice)),
        choice,
      );
    }

    expect(listPickerTransitionLabel(ListPickerTransition.slide), 'Slide');
    expect(listPickerTransitionLabel(ListPickerTransition.slideUp), 'Slide up');
    expect(listPickerTransitionLabel(ListPickerTransition.slideDown), 'Slide down');
    expect(listPickerTransitionLabel(ListPickerTransition.flip), 'Flip');
    expect(listPickerTransitionLabel(ListPickerTransition.zoomIn), 'Zoom in');
    expect(listPickerTransitionLabel(ListPickerTransition.zoomOut), 'Zoom out');
    expect(listPickerTransitionLabel(ListPickerTransition.cardZoom), 'From card');
  });

  test('each Lists transition starts on the list and ends on the selection page', () {
    for (final choice in ListPickerTransition.values) {
      final listStart = listPickerListPose(choice, 0);
      final selectionEnd = listPickerSelectionPose(choice, 1);
      expect(listStart.translation, Offset.zero);
      expect(listStart.scale, 1);
      expect(listStart.opacity, 1);
      expect(listStart.rotationY, 0);
      expect(selectionEnd.translation, Offset.zero);
      expect(selectionEnd.scale, 1);
      expect(selectionEnd.opacity, 1);
      expect(selectionEnd.rotationY, 0);
    }
  });

  test('Slide up lifts the list and brings the selection page up from the bottom', () {
    expect(listPickerListPose(ListPickerTransition.slideUp, 1).translation, const Offset(0, -1));
    expect(listPickerSelectionPose(ListPickerTransition.slideUp, 0).translation, const Offset(0, 1));
    expect(listPickerListPose(ListPickerTransition.slideUp, 0.5).translation, const Offset(0, -0.5));
    expect(listPickerSelectionPose(ListPickerTransition.slideUp, 0.5).translation, const Offset(0, 0.5));
  });

  test('Slide down drops the list and brings the selection page down from the top', () {
    expect(listPickerListPose(ListPickerTransition.slideDown, 1).translation, const Offset(0, 1));
    expect(listPickerSelectionPose(ListPickerTransition.slideDown, 0).translation, const Offset(0, -1));
  });

  test('Flip turns the list away, then turns the selection page in', () {
    final listHalf = listPickerListPose(ListPickerTransition.flip, 0.5);
    final selectionHalf = listPickerSelectionPose(ListPickerTransition.flip, 0.5);
    expect(listHalf.rotationY, math.pi / 2);
    expect(listHalf.opacity, 0);
    expect(selectionHalf.rotationY, -math.pi / 2);
    expect(selectionHalf.opacity, 1);
    expect(listPickerListPose(ListPickerTransition.flip, 0.25).opacity, 1);
    expect(listPickerSelectionPose(ListPickerTransition.flip, 0.25).opacity, 0);
  });

  test('Zoom in grows the selection page and zoom out settles it from larger', () {
    expect(listPickerSelectionPose(ListPickerTransition.zoomIn, 0).scale, 1 - listPickerZoom);
    expect(listPickerSelectionPose(ListPickerTransition.zoomIn, 0).opacity, 0);
    expect(listPickerListPose(ListPickerTransition.zoomIn, 1).scale, 1 + listPickerZoom);
    expect(listPickerSelectionPose(ListPickerTransition.zoomOut, 0).scale, 1 + listPickerZoom);
    expect(listPickerListPose(ListPickerTransition.zoomOut, 1).scale, 1 - listPickerZoom);
  });

  test('From card grows the list page from the selection card to the full page', () {
    expect(listPickerListPose(ListPickerTransition.cardZoom, 0).opacity, 1);
    expect(listPickerSelectionPose(ListPickerTransition.cardZoom, 1).opacity, 1);
    expect(listPickerListPose(ListPickerTransition.cardZoom, 1).opacity, 1);
    expect(listPickerSelectionPose(ListPickerTransition.cardZoom, 0).opacity, 1);
    expect(listPickerCardProgress(1), 0);
    expect(listPickerCardProgress(0), 1);
    expect(listPickerCardId(combinedTypeId: 'sys_shopping'), 'combined:sys_shopping');
    expect(listPickerCardId(listId: 'groceries'), 'groceries');

    const card = ListPickerBox(left: 16, top: 200, width: 320, height: 88, radius: 18);
    final open = listPickerCardPageBox(card: card, pageWidth: 400, pageHeight: 800, t: 1);
    final shut = listPickerCardPageBox(card: card, pageWidth: 400, pageHeight: 800, t: 0);
    final mid = listPickerCardPageBox(card: card, pageWidth: 400, pageHeight: 800, t: 0.5);
    expect(open.left, 16);
    expect(open.top, 200);
    expect(open.width, 320);
    expect(open.height, 88);
    expect(shut.left, 0);
    expect(shut.top, 0);
    expect(shut.width, 400);
    expect(shut.height, 800);
    expect(shut.radius, 0);
    expect(mid.left, 8);
    expect(mid.top, 100);
    expect(mid.width, 360);
    expect(mid.height, 444);
    expect(mid.radius, 9);
  });

  testWidgets('a hidden Lists page does not take taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ListPickerMotion(
            pose: listPickerSelectionPose(ListPickerTransition.flip, 0),
            child: GestureDetector(
              onTap: () => taps++,
              child: const SizedBox.expand(child: Text('Lists')),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Lists'), warnIfMissed: false);
    expect(taps, 0);
  });
}
