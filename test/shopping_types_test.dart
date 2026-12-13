import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/canonical_aisles.dart';
import 'package:listicle_v2/models/app_list_type.dart';
import 'package:listicle_v2/models/macro_list.dart';
import 'package:listicle_v2/providers/macro_list_provider.dart';
import 'package:listicle_v2/providers/settings_provider.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:listicle_v2/widgets/share_list_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

MacroList _list({required String id, required String name, required String typeId}) {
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

  test('shopping is the only system type', () {
    expect(AppListType.systemDefaults, [AppListType.shopping]);
    expect(AppListType.systemDefaults.single.id, shoppingTypeId);
  });

  test('shopping stays the only loaded type', () async {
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
    });
    final settings = SettingsProvider();
    await _waitForSettings(settings);

    expect(settings.allTypes, [AppListType.shopping]);
    expect(settings.getTypeById('custom_wine'), AppListType.shopping);
    expect(settings.getTypeById(shoppingTypeId).axis1Label, AppListType.shopping.axis1Label);
    expect(settings.getTypeById(shoppingTypeId).axis2Label, AppListType.shopping.axis2Label);
    expect(settings.getAxis1Groups('sys_movies'), isEmpty);
    expect(settings.getAxis2Groups('sys_movies'), isEmpty);
    expect(settings.getAxis1Groups(shoppingTypeId), isNotEmpty);
    expect(settings.getAxis2Groups(shoppingTypeId), isNotEmpty);
  });

  test('a new list cannot be created as another type', () async {
    final lists = MacroListProvider.seeded(lists: const []);
    expect(await lists.addList('Watch Later', 'sys_movies'), isNull);
    expect(lists.lists, isEmpty);
    expect(await lists.addList('Groceries', shoppingTypeId), isNotNull);
    expect(lists.lists.single.typeId, shoppingTypeId);
  });

  testWidgets('a new share opens only for a shopping list', (tester) async {
    final shopping = _list(id: 'a', name: 'Groceries', typeId: shoppingTypeId);
    final movies = _list(id: 'm', name: 'Watch Later', typeId: 'sys_movies');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => ShareListSheet.show(context, shopping),
                  child: const Text('Share shopping'),
                ),
                TextButton(
                  onPressed: () => ShareListSheet.show(context, movies),
                  child: const Text('Share movies'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Share movies'));
    await tester.pumpAndSettle();
    expect(find.text('Share List'), findsNothing);

    await tester.tap(find.text('Share shopping'));
    await tester.pumpAndSettle();
    expect(find.text('Share List'), findsOneWidget);
    expect(find.text('Invite someone to edit "Groceries" with you.'), findsOneWidget);
  });
}
