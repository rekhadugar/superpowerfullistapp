import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/store_offer.dart';
import 'package:listicle_v2/widgets/store_offer_prompt.dart';

void main() {
  const stores = ['Any', 'Costco', 'Target', 'Walmart'];
  const dictionary = {'milk', 'sprout', 'organic'};

  StoreOffer? offer(String title, {Set<String> keys = dictionary, List<String> known = stores}) {
    return proposeStoreOffer(rawTitle: title, knownStores: known, dictionaryKeys: keys);
  }

  test('an unknown shop after from is offered without the trailing food word', () {
    final samosa = offer('Sukhi Samosa from Prabhu Groceries organic');
    expect(samosa, isNotNull);
    expect(samosa!.name, 'Prabhu Groceries');
    expect(samosa.title, 'Sukhi Samosa');
    expect(samosa.phrase, 'Prabhu Groceries organic');

    final applied = applyStoreOffer(
      title: 'Sukhi Samosa',
      tags: const ['Prabhu Groceries organic'],
      offer: samosa,
      confirmedName: 'Prabhu Groceries',
    );
    expect(applied.title, 'Sukhi Samosa');
    expect(applied.tags, isEmpty);
    expect(applied.store, 'Prabhu Groceries');
  });

  test('a phrase still in the name is removed when the store is confirmed', () {
    final samosa = offer('Sukhi Samosa from Prabhu Groceries')!;
    final applied = applyStoreOffer(
      title: 'Sukhi Samosa from Prabhu Groceries',
      tags: const [],
      offer: samosa,
      confirmedName: 'Prabhu Market',
    );
    expect(applied.title, 'Sukhi Samosa');
    expect(applied.store, 'Prabhu Market');
  });

  test('false from phrases and a catalog store are not offered', () {
    expect(offer('Juice from concentrate'), isNull);
    expect(offer('Sauce from scratch'), isNull);
    expect(offer('Milk from the back'), isNull);
    expect(offer('Almonds from California'), isNull);
    expect(offer('Chicken at room temperature'), isNull);
    expect(offer('2% Milk from Aldi', keys: const {'milk'}), isNull);
    expect(offer('Brussels sprouts'), isNull);
    expect(offer('Milk from home'), isNull);
  });

  test('a close catalog spelling uses the catalog name, and a longer name stays', () {
    expect(offer('Milk from Krogers')!.name, 'Kroger');
    expect(offer('Rice from Patel Foods')!.name, 'Patel Foods');
  });

  test('a saved spelling wins, and Any is refused', () {
    expect(confirmedStoreName('  prabhu groceries ', const ['Prabhu Groceries']), 'Prabhu Groceries');
    expect(confirmedStoreName('Corner Shop', const ['Costco']), 'Corner Shop');
    expect(confirmedStoreName('Any', const ['Costco']), '');
    expect(confirmedStoreName('   ', const []), '');
  });

  testWidgets('tapping the store name edits it before save', (tester) async {
    String? saved;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            saved = await showStoreNameDialog(context, 'Prabhu Groceries');
          },
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Add store'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.enabledBorder, isA<OutlineInputBorder>());
    await tester.tap(find.text('Prabhu Groceries'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Patel Brothers');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, 'Patel Brothers');
  });
}
