import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/canonical_aisles.dart';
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
  String ownerId = 'u',
  List<String>? editors,
  int total = 2,
}) {
  return MacroList(
    id: id,
    name: name,
    typeId: typeId,
    createdAt: DateTime(2026, 1, 1),
    editors: editors ?? [ownerId],
    ownerId: ownerId,
    totalItemCount: total,
    editorProfiles: const {},
  );
}

Future<void> _waitForSettings(SettingsProvider settings) async {
  for (var i = 0; i < 20 && !settings.isInitialized; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('owned non-shopping lists are the ones this account can delete', () {
    final lists = [
      _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
      _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies', total: 4),
      _list(
        id: 'shared',
        name: 'Their Tasks',
        typeId: 'sys_tasks',
        ownerId: 'ada',
        editors: const ['ada', 'u'],
      ),
    ];
    expect(ownedNonShoppingLists(lists, 'u').map((list) => list.id), ['m']);
  });

  test('an owned non-shopping list is deleted and a shopping list stays', () async {
    final lists = MacroListProvider.seeded(
      lists: [
        _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
        _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies', total: 4),
      ],
      activeListId: 'm',
    );

    await lists.retireOwnedNonShoppingLists();

    expect(lists.lists.map((list) => list.id), ['a']);
    expect(lists.lists.single.typeId, shoppingTypeId);
    expect(lists.activeListId, 'a');
    expect(lists.lastCreatedName, isNull);
  });

  test('a non-shopping list this account only edits is not deleted', () async {
    final lists = MacroListProvider.seeded(
      lists: [
        _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
        _list(
          id: 'shared',
          name: 'Their Tasks',
          typeId: 'sys_tasks',
          ownerId: 'ada',
          editors: const ['ada', 'u'],
        ),
      ],
      activeListId: 'shared',
    );

    await lists.retireOwnedNonShoppingLists();
    await lists.deleteList('shared');

    expect(lists.lists.map((list) => list.id), ['a', 'shared']);
    expect(lists.activeListId, 'a');
  });

  test('Groceries is created only after owned non-shopping lists are gone', () async {
    final lists = MacroListProvider.seeded(
      lists: [
        _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies'),
      ],
      activeListId: 'm',
    );

    expect(needsStarterShoppingList(lists.lists), isTrue);
    await lists.retireOwnedNonShoppingLists();

    expect(lists.lists, hasLength(1));
    expect(lists.lists.single.name, 'Groceries');
    expect(lists.lists.single.typeId, shoppingTypeId);
    expect(lists.lastCreatedName, 'Groceries');
    expect(lists.activeListId, lists.lists.single.id);
  });

  test('retired type settings leave the device and shopping settings stay', () async {
    SharedPreferences.setMockInitialValues({
      'custom_list_types': jsonEncode([
        {
          'id': 'custom_wine',
          'name': 'Wine',
          'axis1Label': 'Region',
          'axis2Label': 'Varietal',
          'iconCodePoint': Icons.list.codePoint,
        },
      ]),
      'map_axis1_groups': jsonEncode({
        shoppingTypeId: [
          {'id': 's1', 'name': 'Costco', 'subtitle': '', 'isLocked': false},
        ],
        'sys_movies': [
          {'id': 'g1', 'name': 'Netflix', 'subtitle': '', 'isLocked': false},
        ],
      }),
      'map_axis2_groups': jsonEncode({
        shoppingTypeId: [
          {'id': 'a1', 'name': 'Produce', 'subtitle': '', 'isLocked': false},
        ],
        'sys_movies': [
          {'id': 'a2', 'name': 'Genre', 'subtitle': '', 'isLocked': false},
        ],
      }),
      'map_anchor_axis1': jsonEncode({shoppingTypeId: false, 'sys_movies': true}),
      'map_anchor_axis2': jsonEncode({shoppingTypeId: true, 'sys_movies': false}),
      'map_store_aisle_paths': jsonEncode({
        shoppingTypeId: {
          'costco': ['Produce'],
        },
        'sys_movies': {
          'netflix': ['Genre'],
        },
      }),
      'default_sort_by_type': jsonEncode({shoppingTypeId: 'name', 'sys_movies': 'name'}),
      'quick_add_unit_by_type': jsonEncode({shoppingTypeId: 'pcs', 'sys_movies': 'pcs'}),
      'quick_add_list_by_type': jsonEncode({shoppingTypeId: 'a', 'sys_movies': 'm'}),
    });

    final settings = SettingsProvider();
    await _waitForSettings(settings);
    expect(settings.getAxis1Groups('sys_movies'), isNotEmpty);

    await settings.dropRetiredTypeSettings();
    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getString('custom_list_types'), isNull);
    expect(settings.getAxis1Groups('sys_movies'), isEmpty);
    expect(settings.getAxis2Groups('sys_movies'), isEmpty);
    expect(settings.getAxis1Groups(shoppingTypeId).map((group) => group.name), contains('Costco'));
    expect(settings.getAxis2Groups(shoppingTypeId), isNotEmpty);
    expect(settings.hasCustomAislePath(shoppingTypeId, 'Costco'), isTrue);
    expect(settings.hasCustomAislePath('sys_movies', 'Netflix'), isFalse);
    expect(settings.defaultUnitFor(shoppingTypeId), 'pcs');
    expect(settings.preferredAddList(shoppingTypeId), 'a');
    expect(settings.preferredAddList('sys_movies'), isNull);

    final axis1 = jsonDecode(prefs.getString('map_axis1_groups')!) as Map<String, dynamic>;
    expect(axis1.keys, [shoppingTypeId]);
    expect(axis1.containsKey('sys_movies'), isFalse);
  });

  testWidgets('an editor-only non-shopping list is not shown and is not opened', (tester) async {
    String? openedId;
    final lists = MacroListProvider.seeded(
      lists: [
        _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId),
        _list(
          id: 'shared',
          name: 'Their Tasks',
          typeId: 'sys_tasks',
          ownerId: 'ada',
          editors: const ['ada', 'u'],
        ),
      ],
      activeListId: 'shared',
    );
    await lists.retireOwnedNonShoppingLists();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: lists),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ListSelectionScreen(
            onOpenList: (id) => openedId = id,
            onOpenCombined: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Their Tasks'), findsNothing);
    expect(openedId, isNull);
    expect(lists.lists.map((list) => list.id), contains('shared'));

    await tester.tap(find.text('Groceries'));
    await tester.pump();
    expect(openedId, 'a');
  });
}
