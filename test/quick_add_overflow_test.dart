import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/quick_add_merge.dart';
import 'package:listicle_v2/theme/app_constants.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:listicle_v2/widgets/quick_add_suggestions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpPanel(
    WidgetTester tester, {
    required List<QuickAddSuggestion> suggestions,
    double width = 288,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: QuickAddSuggestions(
              query: 'sukhi',
              suggestions: suggestions,
              geometry: FluidGeometry(1),
              onSuggestion: (_) {},
              onCreate: () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'long category and store badges stay inside a narrow suggestion row',
    (tester) async {
      await pumpPanel(
        tester,
        suggestions: const [
          QuickAddSuggestion(
            title: 'Sukhi Samosa',
            category: 'Hardware & Home Improvement',
            store: 'Prabhu Groceries',
            unit: 'pcs',
            tags: [],
            quantity: 1,
            keepCategory: false,
          ),
        ],
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Sukhi Samosa'), findsOneWidget);
    },
  );

  testWidgets('short badges stay fully visible', (tester) async {
    await pumpPanel(
      tester,
      width: 360,
      suggestions: const [
        QuickAddSuggestion(
          title: 'Sukhi',
          category: 'Dairy & Eggs',
          store: 'Any',
          unit: 'pcs',
          tags: [],
          quantity: 1,
          keepCategory: false,
        ),
      ],
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Dairy & Eggs'), findsOneWidget);
    expect(find.text('Any'), findsOneWidget);
    final title = tester.widget<Text>(find.text('Sukhi'));
    final category = tester.widget<Text>(find.text('Dairy & Eggs'));
    expect(title.style?.fontSize, AppConstants.titleFontSize);
    expect(category.style?.fontSize, AppConstants.captionFontSize);
    final row = tester.getSize(
      find.ancestor(of: find.text('Sukhi'), matching: find.byType(InkWell)),
    );
    expect(row.height, lessThan(AppConstants.baseCardHeight));
    final card = tester.widget<DecoratedBox>(
      find.byKey(const Key('quickAddSuggestionCard')),
    );
    final decoration = card.decoration as BoxDecoration;
    expect(decoration.color, isNot(AppColors.surfaceLight));
    expect(decoration.color, AppSurfaces.suggestionFill(Brightness.light));
    expect(decoration.border, isNotNull);
    final anyPill = tester.getSize(
      find
          .ancestor(of: find.text('Any'), matching: find.byType(Container))
          .first,
    );
    expect(anyPill.width, lessThan(120));
  });
}
