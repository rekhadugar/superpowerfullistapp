import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/sticky_header_engine.dart';
import 'package:listicle_v2/theme/app_constants.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:listicle_v2/widgets/section_header.dart';

void main() {
  testWidgets('a list section heading uses the shop aisle style', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(body: SectionHeader(title: 'Produce')),
    ));

    final text = tester.widget<Text>(find.text('PRODUCE'));
    expect(text.style?.fontSize, AppConstants.captionFontSize);
    expect(text.style?.fontWeight, FontWeight.w600);
    expect(text.style?.color, AppColors.primaryAction.withValues(alpha: 0.8));

    expect(tester.getSize(find.byType(SectionHeader)).height, AppConstants.headerHeight);

    final padding = tester.widget<Container>(find.descendant(
      of: find.byType(SectionHeader),
      matching: find.byType(Container),
    )).padding as EdgeInsets;
    expect(padding.left, AppConstants.sectionHeaderHorizontalPadding);
    expect(padding.bottom, AppConstants.headerBottomPadding);
  });

  test('a section heading advances the scroll cache by the header band', () {
    final offsets = StickyHeaderEngine.calculateSpatialCache(['Produce', 'Dairy']);
    expect(offsets[1], AppConstants.headerHeight);
  });
}
