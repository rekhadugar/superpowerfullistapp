import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/screens/axis_selector_screen.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:listicle_v2/providers/settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpSelector(WidgetTester tester, {required bool stores}) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SettingsProvider(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: AxisSelectorScreen(
            isAxis1: stores,
            typeId: 'sys_shopping',
            selected: stores ? 'Target' : 'Produce',
            choices: stores
                ? const ['Target', 'Kroger', 'Aldi']
                : const ['Produce', 'Dairy & Eggs', 'Frozen'],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the store title becomes the search field', (tester) async {
    await pumpSelector(tester, stores: true);

    expect(find.text('Search or Add Stores'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Search or Add Stores'));
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.hintText, 'Search or Add Stores');

    await tester.enterText(find.byType(TextField), 'Kro');
    await tester.pump();

    expect(find.text('Kroger'), findsOneWidget);
    expect(find.text('Aldi'), findsNothing);
  });

  testWidgets('the category title becomes the search field', (tester) async {
    await pumpSelector(tester, stores: false);

    expect(find.text('Search or Add Categories'), findsOneWidget);

    await tester.tap(find.text('Search or Add Categories'));
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.hintText, 'Search or Add Categories');

    await tester.enterText(find.byType(TextField), 'Dai');
    await tester.pump();

    expect(find.text('Dairy & Eggs'), findsOneWidget);
    expect(find.text('Frozen'), findsNothing);
  });
}
