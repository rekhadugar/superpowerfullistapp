import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/sticky_header_engine.dart';
import 'package:listicle_v2/engine/store_brands.dart';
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
    expect(text.style?.fontSize, AppConstants.headerFontSize);
    expect(find.byType(IconButton), findsNothing);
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

  testWidgets('a category header shows an up or down arrow and keeps its height', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SectionHeader(title: 'Dairy', compact: false, onCompactToggle: () => taps++),
      ),
    ));

    expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
    expect(tester.getSize(find.byType(SectionHeader)).height, AppConstants.headerHeight);
    final textCenter = tester.getRect(find.text('DAIRY')).center.dy;
    final iconCenter = tester.getRect(find.byIcon(Icons.keyboard_arrow_up_rounded)).center.dy;
    expect(iconCenter, closeTo(textCenter, 1));
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
    expect(taps, 1);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SectionHeader(title: 'Dairy', compact: true, onCompactToggle: () {}),
      ),
    ));
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    expect(tester.getSize(find.byType(SectionHeader)).height, AppConstants.headerHeight);
  });

  testWidgets('a store heading uses that store color', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(body: SectionHeader(title: 'Costco')),
    ));

    final text = tester.widget<Text>(find.text('COSTCO'));
    expect(text.style?.color, StoreBrands.match('Costco')?.primary);
    expect(tester.getSize(find.byType(SectionHeader)).height, AppConstants.headerHeight);
  });

  testWidgets('a settings group label matches the aisle caption', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(body: PageSectionLabel('Account')),
    ));

    final text = tester.widget<Text>(find.text('ACCOUNT'));
    expect(text.style?.fontSize, AppConstants.headerFontSize);
    expect(text.style?.fontWeight, FontWeight.w600);
    expect(text.style?.color, AppColors.primaryAction.withValues(alpha: 0.8));
  });

  test('a section heading advances the scroll cache by the header band', () {
    final offsets = StickyHeaderEngine.calculateSpatialCache(['Produce', 'Dairy']);
    expect(offsets[1], AppConstants.headerHeight);
  });
}
