import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/store_brands.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:listicle_v2/widgets/edit_sheet_controls.dart';

void main() {
  test('the grocery catalog keeps each chain and its first accent', () {
    expect(StoreBrands.all, hasLength(73));
    expect(StoreBrands.names, containsAll(['Costco', 'H-E-B', "Trader Joe's", 'Whole Foods']));

    final costco = StoreBrands.match('costco');
    expect(costco?.primary, const Color(0xFFC8102E));
    expect(costco?.text, const Color(0xFF0032A0));

    final aldi = StoreBrands.match('ALDI');
    expect(aldi?.primary, const Color(0xFF0033A0));
    expect(aldi?.text, const Color(0xFF00B5E2));

    expect(StoreBrands.match('H-E-B')?.name, 'H-E-B');
    expect(StoreBrands.match('heb')?.name, 'H-E-B');
    expect(StoreBrands.match('The Fresh Market')?.name, 'Fresh Market');
    expect(StoreBrands.match('Giant Eagle')?.name, 'Giant Eagle');
    expect(StoreBrands.match('Giant')?.name, 'Giant');
    expect(StoreBrands.match('Dairy') , isNull);
  });

  testWidgets('a store pill is light grey and the lettering uses the store color', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: EditChoiceChip(label: 'Costco', isSelected: false, onTap: () {}),
      ),
    ));

    final text = tester.widget<Text>(find.text('Costco'));
    expect(text.style?.color, const Color(0xFFC8102E));

    final decoration = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).decoration as BoxDecoration;
    expect(decoration.color, AppTheme.lightTheme.dividerColor.withValues(alpha: 0.3));
  });

  test('a list keeps its own store spelling and gains the missing chains', () {
    final merged = StoreBrands.merge(['Any', 'costco', 'Corner Shop']);
    expect(merged.first, 'Any');
    expect(merged.where((name) => StoreBrands.normalize(name) == 'costco'), ['costco']);
    expect(merged, contains('Kroger'));
    expect(merged, contains('Corner Shop'));
  });
}
