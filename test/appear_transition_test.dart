import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/page_slide.dart';
import 'package:listicle_v2/models/list_item.dart';
import 'package:listicle_v2/models/macro_list.dart';
import 'package:listicle_v2/providers/list_provider.dart';
import 'package:listicle_v2/providers/macro_list_provider.dart';
import 'package:listicle_v2/providers/settings_provider.dart';
import 'package:listicle_v2/providers/shopping_provider.dart';
import 'package:listicle_v2/theme/app_theme.dart';
import 'package:listicle_v2/widgets/appear_surface.dart';
import 'package:listicle_v2/widgets/fluid_edit_sheet.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('a new surface starts faded and then eases in', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AppearSurface(child: Text('Suggestions')),
      ),
    );

    final fade = tester.widget<Opacity>(find.byType(Opacity));
    expect(fade.opacity, 0);

    await tester.pump(pageSlideDuration);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
  });

  testWidgets('the edit sheet starts below the screen and slides up', (tester) async {
    final lists = ListProvider();
    lists.seedItemsForTest([
      ListItem(id: 'milk', title: 'Milk', category: 'Dairy & Eggs', type: 'Target'),
    ]);
    final macros = MacroListProvider.seeded(
      lists: [
        MacroList(
          id: 'a',
          name: 'Groceries',
          typeId: 'sys_shopping',
          createdAt: DateTime(2026, 1, 1),
          editors: const ['u'],
          ownerId: 'u',
          editorProfiles: const {},
        ),
      ],
      activeListId: 'a',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider<MacroListProvider>.value(value: macros),
          ChangeNotifierProvider<ListProvider>.value(value: lists),
          ChangeNotifierProvider(create: (_) => ShoppingProvider(lists)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Stack(children: [FluidEditSheet()]),
          ),
        ),
      ),
    );

    expect(find.byType(AnimatedPositioned), findsNothing);

    lists.setEditItem('milk');
    await tester.pump();

    final sheet = find.byKey(const Key('editSheetMotion'));
    final opening = tester.widget<AnimatedPositioned>(sheet);
    expect(opening.bottom, lessThan(0));
    final closedTop = tester.getTopLeft(sheet).dy;

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    final midTop = tester.getTopLeft(sheet).dy;
    expect(midTop, lessThan(closedTop));

    await tester.pump(pageSlideDuration);
    final openTop = tester.getTopLeft(sheet).dy;
    expect(openTop, lessThan(midTop));
    expect(tester.widget<AnimatedPositioned>(sheet).bottom, 0);

    lists.setEditItem(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    final closingTop = tester.getTopLeft(sheet).dy;
    expect(closingTop, greaterThan(openTop));

    await tester.pump(pageSlideDuration);
    await tester.pump(pageSlideDuration);
    expect(sheet, findsNothing);
    lists.dispose();
  });
}
