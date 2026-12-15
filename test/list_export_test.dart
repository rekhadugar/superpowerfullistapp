import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/list_export.dart';
import 'package:listicle_v2/models/list_item.dart';
import 'package:listicle_v2/models/macro_list.dart';
import 'package:listicle_v2/providers/macro_list_provider.dart';
import 'package:listicle_v2/widgets/export_sheet.dart';
import 'package:provider/provider.dart';

ListItem _item({
  required String title,
  String category = 'Produce',
  String store = 'Any',
  double quantity = 0,
  String unit = 'pcs',
  List<String> tags = const [],
  bool completed = false,
  bool deleted = false,
}) {
  return ListItem(
    id: title,
    title: title,
    category: category,
    type: store,
    quantity: quantity,
    unit: unit,
    attributeRows: tags,
    isCompleted: completed,
    isDeleted: deleted,
  );
}

void main() {
  test('a text copy keeps active items and leaves recent rows out', () {
    final text = listAsText('Groceries', [
      _item(title: 'Milk', category: 'Dairy', store: 'Aldi', quantity: 2, tags: ['organic']),
      _item(title: 'Bananas', quantity: 0),
      _item(title: 'Eggs', completed: true),
      _item(title: 'Old bread', deleted: true),
    ]);

    expect(text, contains('Groceries'));
    expect(text, contains('Dairy'));
    expect(text, contains('- Milk - 2 pcs · Aldi · organic'));
    expect(text, contains('- Bananas'));
    expect(text, isNot(contains('Eggs')));
    expect(text, isNot(contains('Old bread')));
  });

  test('an empty list says there are no items', () {
    expect(listAsText('Groceries', const []), 'Groceries\n\nNo items.');
  });

  test('CSV keeps a comma inside a name and includes the list', () {
    final csvText = listsAsCsv([
      ExportList(
        name: 'Groceries',
        items: [_item(title: 'Milk, whole', quantity: 1, unit: 'gal', store: 'Kroger')],
      ),
    ]);

    expect(csvText.split(RegExp(r'\r?\n')).first, 'List,Item,Quantity,Unit,Store,Category,Tags');
    expect(csvText, contains('Groceries,"Milk, whole",1,gal,Kroger,Produce,'));
  });

  test('a file name drops characters a share sheet cannot save', () {
    expect(exportFileName('Costco / weekly', 'csv'), 'Costco weekly.csv');
    expect(exportFileName('   ', 'txt'), 'Listicle.txt');
  });

  testWidgets('Export offers one list or all lists, as text or CSV', (tester) async {
    final lists = MacroListProvider.seeded(
      lists: [
        MacroList(
          id: 'g',
          name: 'Groceries',
          typeId: 'sys_shopping',
          createdAt: DateTime(2026, 1, 1),
          editors: const ['u'],
          ownerId: 'u',
          editorProfiles: const {},
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<MacroListProvider>.value(
        value: lists,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => ExportSheet.show(context),
              child: const Text('Open export'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open export'));
    await tester.pumpAndSettle();

    expect(find.text('Export'), findsWidgets);
    expect(find.text('All lists'), findsOneWidget);
    expect(find.text('One list'), findsOneWidget);
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('CSV'), findsOneWidget);

    await tester.tap(find.text('One list'));
    await tester.pump();
    expect(find.text('Groceries'), findsOneWidget);
  });
}
