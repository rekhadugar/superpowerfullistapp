import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/screens/coming_soon_screen.dart';
import 'package:listicle_v2/theme/app_theme.dart';

void main() {
  testWidgets('Recipes and Meal Planner placeholders say they are coming soon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ComingSoonScreen(
          title: 'Recipes',
          message: 'Recipes are coming soon.',
        ),
      ),
    );

    expect(find.text('Recipes'), findsOneWidget);
    expect(find.text('Recipes are coming soon.'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ComingSoonScreen(
          title: 'Meal Planner',
          message: 'Meal Planner is coming soon.',
        ),
      ),
    );

    expect(find.text('Meal Planner'), findsOneWidget);
    expect(find.text('Meal Planner is coming soon.'), findsOneWidget);
  });
}
