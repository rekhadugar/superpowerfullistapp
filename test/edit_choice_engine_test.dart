import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/edit_choice_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('placeholders and duplicates are left out of edit choices', () {
    final choices = EditChoiceEngine.appendUnique(
      const ['Dairy'],
      const ['Dairy', 'Any', '', 'Bakery'],
      excluded: EditChoiceEngine.placeholders,
    );

    expect(choices, ['Dairy', 'Bakery']);
  });

  test('starter units stay first and a new unit is appended once', () {
    final units = EditChoiceEngine.units(const ['pcs', 'bunch', 'bunch']);

    expect(units.first, 'pcs');
    expect(units.last, 'bunch');
    expect(units.where((unit) => unit == 'bunch').length, 1);
  });

  test('tag suggestions keep the starter tags and stop at the limit', () {
    final tags = EditChoiceEngine.popularTags(
      dictionaryTags: List.generate(20, (index) => 'tag$index'),
      itemTags: const ['organic'],
    );

    expect(tags.take(5), EditChoiceEngine.starterTags);
    expect(tags.length, EditChoiceEngine.maxTagSuggestions);
  });

  test('the selected choice starts the row and a later pick stays in place', () {
    final opened = EditChoiceEngine.axisRow(
      previous: const [],
      available: const ['Costco', 'Target', 'Aldi'],
      selected: 'Target',
      pinSelected: true,
    );
    expect(opened, ['Target', 'Costco', 'Aldi']);

    final picked = EditChoiceEngine.axisRow(
      previous: opened,
      available: const ['Costco', 'Target', 'Aldi'],
      selected: 'Aldi',
      pinSelected: false,
    );
    expect(picked, ['Target', 'Costco', 'Aldi']);
  });

  test('search keeps the current order and offers add only for a new name', () {
    const choices = ['Target', 'Costco', 'Aldi'];

    final all = EditChoiceEngine.filterAxisChoices(choices: choices, query: '  ');
    expect(all.matches, choices);
    expect(all.addition, isNull);

    final narrowed = EditChoiceEngine.filterAxisChoices(choices: choices, query: 'co');
    expect(narrowed.matches, ['Costco']);
    expect(narrowed.addition, 'co');

    final existing = EditChoiceEngine.filterAxisChoices(choices: choices, query: 'costco');
    expect(existing.matches, ['Costco']);
    expect(existing.addition, isNull);

    final missing = EditChoiceEngine.filterAxisChoices(choices: choices, query: 'Jewel');
    expect(missing.matches, isEmpty);
    expect(missing.addition, 'Jewel');
  });

  test('a short mistype and a longer spelling still find the store', () {
    const choices = ['Target', 'Krispy Kreme', 'Kroger', 'Aldi', 'Walmart'];

    final mistype = EditChoiceEngine.filterAxisChoices(choices: choices, query: 'KRI');
    expect(mistype.addition, 'KRI');
    expect(mistype.matches, ['Krispy Kreme', 'Kroger']);

    final plural = EditChoiceEngine.filterAxisChoices(choices: choices, query: 'Krogers');
    expect(plural.addition, 'Krogers');
    expect(plural.matches, ['Kroger']);

    final apostrophe = EditChoiceEngine.filterAxisChoices(choices: choices, query: "Kroger's");
    expect(apostrophe.addition, "Kroger's");
    expect(apostrophe.matches, ['Kroger']);

    final exact = EditChoiceEngine.filterAxisChoices(choices: choices, query: 'kroger');
    expect(exact.addition, isNull);
    expect(exact.matches.first, 'Kroger');

    final tooFar = EditChoiceEngine.filterAxisChoices(choices: choices, query: 'wwm');
    expect(tooFar.matches, isEmpty);
    expect(tooFar.addition, 'wwm');
  });

  test('a chip row stops when the next chip would crowd out add', () {
    const style = TextStyle(fontSize: 14, fontWeight: FontWeight.bold);
    final wide = EditChoiceEngine.chipsThatFit(
      labels: const ['Milk', 'Bread'],
      maxWidth: 800,
      style: style,
    );
    final narrow = EditChoiceEngine.chipsThatFit(
      labels: const ['Milk', 'Bread'],
      maxWidth: 10,
      style: style,
    );

    expect(wide, ['Milk', 'Bread']);
    expect(narrow, isEmpty);
  });
}
