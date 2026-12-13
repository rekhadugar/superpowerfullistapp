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
