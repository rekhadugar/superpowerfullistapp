import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/canonical_aisles.dart';
import 'package:listicle_v2/models/app_list_type.dart';
import 'package:listicle_v2/models/macro_list.dart';
import 'package:listicle_v2/providers/combined_list_provider.dart';
import 'package:listicle_v2/providers/list_provider.dart';
import 'package:listicle_v2/providers/macro_list_provider.dart';
import 'package:listicle_v2/providers/settings_provider.dart';
import 'package:listicle_v2/screens/default_sort_screen.dart';
import 'package:listicle_v2/screens/quick_add_defaults_screen.dart';
import 'package:listicle_v2/screens/settings_screen.dart';
import 'package:listicle_v2/screens/store_aisle_path_screen.dart';
import 'package:listicle_v2/screens/type_detail_screen.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

MacroList _list({
  required String id,
  required String name,
  required String typeId,
}) {
  return MacroList(
    id: id,
    name: name,
    typeId: typeId,
    createdAt: DateTime(2026, 1, 1),
    editors: const ['u'],
    ownerId: 'u',
    editorProfiles: const {},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpOrganize(WidgetTester tester) async {
    final lists = MacroListProvider.seeded(lists: [
      _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
      _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies'),
    ]);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: lists),
          ChangeNotifierProvider(create: (_) => ListProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: TypeDetailScreen(listType: AppListType.shopping),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('Organize lists opens shopping Lists, Stores, and Categories', (tester) async {
    await pumpOrganize(tester);

    expect(find.byType(TypeDetailScreen), findsOneWidget);
    expect(find.text('Shopping'), findsOneWidget);
    expect(find.text('Lists'), findsOneWidget);
    expect(find.text('Stores'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Watch Later'), findsNothing);
    expect(find.text('Movies & TV'), findsNothing);
    expect(find.text('Custom Type'), findsNothing);
    expect(find.text('New Custom Type'), findsNothing);
  });

  testWidgets('the store aisle route opens from Organize lists', (tester) async {
    await pumpOrganize(tester);

    await tester.tap(find.text('Stores'));
    await tester.pumpAndSettle();

    expect(find.text('Any'), findsWidgets);
    await tester.tap(find.byTooltip('Order Categories').first);
    await tester.pumpAndSettle();

    expect(find.byType(StoreAislePathScreen), findsOneWidget);
  });

  testWidgets('SettingsScreen is the shopping organize page', (tester) async {
    final lists = MacroListProvider.seeded(lists: [
      _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
    ]);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: lists),
          ChangeNotifierProvider(create: (_) => ListProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(TypeDetailScreen), findsOneWidget);
    expect(find.text('Stores'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Tasks & Todos'), findsNothing);
    expect(find.text('Custom Type'), findsNothing);
  });

  testWidgets('Default sort edits shopping without a type list', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const DefaultSortScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Default sort'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Stores'), findsOneWidget);
    expect(find.text('A-Z'), findsOneWidget);
    expect(find.text('Custom Layout'), findsOneWidget);
    expect(find.text('Movies & TV'), findsNothing);
    expect(find.text('Tasks & Todos'), findsNothing);
    expect(find.text('Restaurants'), findsNothing);
  });

  testWidgets('Quick add edits shopping without a type list', (tester) async {
    final lists = MacroListProvider.seeded(lists: [
      _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
      _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies'),
    ]);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: lists),
          ChangeNotifierProvider(create: (_) => CombinedListProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const QuickAddDefaultsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Quick add'), findsOneWidget);
    expect(find.text('UNIT'), findsOneWidget);
    expect(find.text('LIST'), findsOneWidget);
    expect(find.text('pcs'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Groceries'), 80);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Watch Later'), findsNothing);
    expect(find.text('Movies & TV'), findsNothing);
  });
}
