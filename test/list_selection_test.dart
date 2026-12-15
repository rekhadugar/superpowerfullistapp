import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/canonical_aisles.dart';
import 'package:listicle_v2/engine/combined_list.dart';
import 'package:listicle_v2/engine/list_card_actions.dart';
import 'package:listicle_v2/engine/list_selection.dart';
import 'package:listicle_v2/models/macro_list.dart';
import 'package:listicle_v2/providers/macro_list_provider.dart';
import 'package:listicle_v2/providers/settings_provider.dart';
import 'package:listicle_v2/screens/list_selection_screen.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

MacroList _list({
  required String id,
  required String name,
  required String typeId,
  double displayOrder = 100,
  int active = 1,
  int total = 2,
}) {
  return MacroList(
    id: id,
    name: name,
    typeId: typeId,
    displayOrder: displayOrder,
    createdAt: DateTime(2026, 1, 1),
    editors: const ['u'],
    ownerId: 'u',
    activeItemCount: active,
    totalItemCount: total,
    editorProfiles: const {},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('the Lists page keeps shopping lists in saved order', () {
    final lists = shoppingListsForSelection([
      _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies', displayOrder: 50),
      _list(id: 'b', name: 'Party', typeId: shoppingTypeId, displayOrder: 200),
      _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId, displayOrder: 100),
      _list(id: 'c', name: 'Custom', typeId: 'custom_1', displayOrder: 10),
    ]);
    expect(lists.map((list) => list.id), ['a', 'b']);
  });

  test('Groceries is still needed when only other types exist', () {
    expect(needsStarterShoppingList(const []), isTrue);
    expect(
      needsStarterShoppingList([
        _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies'),
      ]),
      isTrue,
    );
    expect(
      needsStarterShoppingList([
        _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
      ]),
      isFalse,
    );
  });

  test('a saved movies list is not the open list', () {
    final lists = [
      _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies'),
      _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
    ];
    expect(shoppingOpenListId(lists: lists, activeListId: 'm'), 'a');
    expect(shoppingOpenListId(lists: lists, activeListId: 'a'), 'a');
    expect(shoppingOpenListId(lists: const [], activeListId: 'm'), isNull);
  });

  test('All Shopping stays open only for two shopping lists', () {
    expect(shoppingCombinedOpen(shoppingTypeId, 2), isTrue);
    expect(shoppingCombinedOpen(shoppingTypeId, 1), isFalse);
    expect(shoppingCombinedOpen('sys_movies', 2), isFalse);
    expect(showsShopThis(shoppingTypeId), isFalse);
    expect(combinedListTitle('Shopping'), 'All Shopping');
  });

  test('an owner menu can stop sharing, and an editor can leave', () {
    expect(
      listCardActions(isOwner: true, editorCount: 1).map(listCardActionLabel),
      ['Share', 'Share as text', 'Rename', 'Delete'],
    );
    expect(
      listCardActions(isOwner: true, editorCount: 2).map(listCardActionLabel),
      ['Share', 'Stop sharing', 'Share as text', 'Rename', 'Delete'],
    );
    expect(
      listCardActions(isOwner: false, editorCount: 2).map(listCardActionLabel),
      ['Share as text', 'Leave'],
    );
  });

  testWidgets('the Lists page shows shopping lists and All Items', (tester) async {
    final lists = MacroListProvider.seeded(
      lists: [
        _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId, displayOrder: 100),
        _list(id: 'b', name: 'Party', typeId: shoppingTypeId, displayOrder: 200),
        _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies'),
        _list(id: 'r', name: 'Date Night', typeId: 'sys_restaurants'),
        _list(id: 'c', name: 'Wine', typeId: 'custom_wine'),
      ],
      activeListId: 'a',
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: lists),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ListSelectionScreen(
            currentUserId: 'u',
            onOpenList: (_) {},
            onOpenCombined: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('SHOPPING'), findsNothing);
    expect(find.text('All Shopping'), findsNothing);
    expect(find.text('All Items'), findsOneWidget);
    expect(find.text('+ New List'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('1 / 2'), findsNWidgets(2));
    expect(find.text('Party'), findsOneWidget);
    expect(find.byTooltip('List options'), findsNWidgets(2));
    expect(find.byTooltip('New list'), findsNothing);
    expect(find.text('Movies & TV'), findsNothing);
    expect(find.text('Watch Later'), findsNothing);
    expect(find.text('Restaurants'), findsNothing);
    expect(find.text('Date Night'), findsNothing);
    expect(find.text('Wine'), findsNothing);
    expect(find.text('All Movies & TV'), findsNothing);
  });

  testWidgets('one shopping list does not show All Items', (tester) async {
    final lists = MacroListProvider.seeded(
      lists: [
        _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
        _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies'),
      ],
      activeListId: 'a',
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: lists),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ListSelectionScreen(
            currentUserId: 'u',
            onOpenList: (_) {},
            onOpenCombined: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('+ New List'), findsOneWidget);
    expect(find.text('All Items'), findsNothing);
    expect(find.text('Watch Later'), findsNothing);
  });

  testWidgets('a list menu renames and deletes that list', (tester) async {
    final lists = MacroListProvider.seeded(
      lists: [
        _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
        _list(id: 'b', name: 'Party', typeId: shoppingTypeId),
      ],
      activeListId: 'a',
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: lists),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ListSelectionScreen(
            currentUserId: 'u',
            onOpenList: (_) {},
            onOpenCombined: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('List options').first);
    await tester.pumpAndSettle();
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Stop sharing'), findsNothing);

    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Weekly');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Groceries'), findsNothing);

    await tester.tap(find.byTooltip('List options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly'), findsNothing);
    expect(find.text('Party'), findsOneWidget);
    expect(find.text('All Items'), findsNothing);
  });
}
