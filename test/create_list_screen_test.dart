import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/canonical_aisles.dart';
import 'package:listicle_v2/providers/macro_list_provider.dart';
import 'package:listicle_v2/providers/settings_provider.dart';
import 'package:listicle_v2/screens/create_list_screen.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<MacroListProvider> pumpCreate(
    WidgetTester tester, {
    bool isFirstLaunch = false,
  }) async {
    final lists = MacroListProvider.seeded(lists: const []);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: lists),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: CreateListScreen(isFirstLaunch: isFirstLaunch),
        ),
      ),
    );
    await tester.pump();
    return lists;
  }

  testWidgets('New List asks only for a name', (tester) async {
    await pumpCreate(tester);

    expect(find.text('New List'), findsOneWidget);
    expect(find.text('LIST NAME'), findsOneWidget);
    expect(find.text('List Type'), findsNothing);
    expect(find.text('LIST TYPE'), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.text('New Custom Type'), findsNothing);
    expect(find.text('Movies & TV'), findsNothing);
    expect(find.text('Restaurants'), findsNothing);
  });

  testWidgets('saving New List writes a shopping list', (tester) async {
    final lists = await pumpCreate(tester);

    await tester.enterText(find.byType(TextFormField), 'Weekend Groceries');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(lists.lastCreatedName, 'Weekend Groceries');
    expect(lists.lastCreatedTypeId, shoppingTypeId);
    expect(lists.lists.single.typeId, shoppingTypeId);
    expect(lists.lists.single.name, 'Weekend Groceries');
  });

  testWidgets('first launch New List uses the same name form', (tester) async {
    final lists = await pumpCreate(tester, isFirstLaunch: true);

    expect(find.text('LIST NAME'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.text('New Custom Type'), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'Groceries');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(lists.lastCreatedTypeId, shoppingTypeId);
  });
}
