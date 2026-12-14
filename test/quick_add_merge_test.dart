import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/dictionary_key.dart';
import 'package:listicle_v2/engine/quick_add_merge.dart';
import 'package:listicle_v2/engine/shopping_resolution.dart';
import 'package:listicle_v2/models/list_item.dart';

void main() {
  test('a checked item is suggested ahead of the same dictionary name', () {
    final personal = suggestionItemsFromList([
      ListItem(
        id: 'milk',
        title: 'Milk',
        category: 'Dairy',
        type: 'Costco',
        unit: 'gal',
        isCompleted: true,
        completedAt: DateTime(2026, 12, 8),
      ),
    ]);
    const dictionary = {'milk': 'Dairy', 'olive oil': 'Pantry'};

    final suggestions = buildQuickAddSuggestions(
      rawQuery: 'mil',
      personal: personal,
      dictionary: dictionary,
      overrides: const {},
      knownStores: const [],
      shoppingList: true,
    );

    expect(suggestions.map((item) => item.title), ['Milk']);
    expect(suggestions.first.store, 'Costco');
    expect(suggestions.first.category, 'Dairy');

    final pantry = buildQuickAddSuggestions(
      rawQuery: 'oli',
      personal: personal,
      dictionary: dictionary,
      overrides: const {},
      knownStores: const [],
      shoppingList: true,
    );
    expect(pantry.map((item) => item.title), ['Olive Oil']);
  });

  test('a misspelled personal name is offered and a farther dictionary name is not', () {
    final personal = suggestionItemsFromList([
      ListItem(id: 'milk', title: 'Milk', category: 'Dairy', type: 'Costco', isCompleted: true),
    ]);

    final suggestions = buildQuickAddSuggestions(
      rawQuery: 'mlik',
      personal: personal,
      dictionary: const {'mix': 'Pantry'},
      overrides: const {},
      knownStores: const [],
      shoppingList: true,
    );

    expect(suggestions.map((item) => item.title), ['Milk']);
  });

  test('the list keeps one suggestion per variant and skips deleted rows', () {
    final suggestions = suggestionItemsFromList([
      ListItem(id: 'gone', title: 'Milk', isDeleted: true),
      ListItem(
        id: 'old',
        title: 'Milk',
        category: 'Dairy',
        type: 'Costco',
        isCompleted: true,
        completedAt: DateTime(2026, 12, 1),
      ),
      ListItem(
        id: 'new',
        title: 'Milk',
        category: 'Dairy',
        type: 'Costco',
        isCompleted: true,
        completedAt: DateTime(2026, 12, 8),
      ),
      ListItem(id: 'other', title: 'Milk', category: 'Dairy', type: 'Target'),
    ]);

    expect(suggestions.map((item) => '${item.title}|${item.store}'), ['Milk|Costco', 'Milk|Target']);

    final merged = buildQuickAddSuggestions(
      rawQuery: 'mil',
      personal: suggestions,
      dictionary: const {'milk': 'Dairy'},
      overrides: const {},
      knownStores: const [],
      shoppingList: true,
    );
    expect(merged.map((item) => '${item.title}|${item.store}'), ['Milk|Costco', 'Milk|Target']);
  });

  test('short grocery names beat long phrases, and cable stays beside cabbage', () {
    const dictionary = {
      'tomato': 'Produce',
      'beef macaroni with tomato sauce': 'Deli & Prepared Foods',
      'milk': 'Dairy & Eggs',
      'mill': 'Home & Kitchen',
      'almond milk': 'Beverages',
      'pea': 'Produce',
      'pear': 'Produce',
      'peach': 'Produce',
      'apple and peach juice': 'Beverages',
      'cable': 'Electronics & Tech',
      'cabbage': 'Produce',
      'audio and video cable adapter': 'Electronics & Tech',
      'usb cable': 'Electronics & Tech',
      'usb flash drive': 'Electronics & Tech',
      'mar snackfood us': 'Snacks & Sweets',
      'hdmi cable': 'Electronics & Tech',
      'corn grits': 'Breakfast & Cereal',
      'bleach': 'Household & Cleaning',
    };

    List<QuickAddSuggestion> suggest(String query) {
      return buildQuickAddSuggestions(
        rawQuery: query,
        personal: const [],
        dictionary: dictionary,
        overrides: const {},
        knownStores: const ['Costco'],
        shoppingList: true,
      );
    }

    final tom = suggest('tom').map((item) => item.title).toList();
    expect(tom.first, 'Tomato');
    expect(tom.indexOf('Tomato'), lessThan(tom.indexOf('Beef Macaroni With Tomato Sauce')));
    final mil = suggest('mil').map((item) => item.title).toList();
    expect(mil.first, 'Milk');
    expect(mil[1], 'Mill');
    expect(mil.indexOf('Milk'), lessThan(mil.indexOf('Almond Milk')));
    expect(suggest('pea').first.title, 'Pea');
    expect(suggest('ble').first.title, 'Bleach');

    final cab = suggest('cab').map((item) => item.title).toList();
    expect(cab.first, 'Cable');
    expect(cab[1], 'Cabbage');
    expect(cab.indexOf('Cabbage'), lessThan(cab.indexOf('Audio And Video Cable Adapter')));

    final usb = suggest('usb').map((item) => item.title).toList();
    expect(usb, containsAll(['USB Cable', 'USB Flash Drive']));
    expect(usb, isNot(contains('Mar Snackfood Us')));
    expect(suggest('hdmi').single.title, 'HDMI Cable');
    expect(dictionaryKey('HDMI Cable'), 'hdmi cable');
    expect(formatSuggestionTitle('2% milk'), '2% Milk');
    expect(formatSuggestionTitle('bbq sauce'), 'BBQ Sauce');
    expect(formatSuggestionTitle('corn grits'), 'Corn Grits');
    expect(dictionaryKey(formatSuggestionTitle('corn grits')), 'corn grits');
  });

  test('a leading amount or store is kept when the suggestion is chosen', () {
    const dictionary = {
      'tomato': 'Produce',
      'yogurt': 'Dairy & Eggs',
    };

    final tomatoes = buildQuickAddSuggestions(
      rawQuery: '2 lbs tom',
      personal: const [],
      dictionary: dictionary,
      overrides: const {},
      knownStores: const ['Costco'],
      shoppingList: true,
    );
    final tomato = tomatoes.first;
    expect(tomato.title, 'Tomato');
    expect(tomato.quantity, 2);
    expect(tomato.unit, 'lbs');
    final savedTomato = resolveShoppingInput(
      rawTitle: tomato.title,
      tags: tomato.tags,
      store: tomato.store,
      category: tomato.category,
      quantity: tomato.quantity,
      unit: tomato.unit,
      shoppingList: true,
      categoryManuallyChosen: tomato.keepCategory,
      storeManuallyChosen: false,
      knownStores: const ['Costco'],
      fallbackAisle: 'Everything Else',
      overrides: const {},
      dictionary: dictionary,
    );
    expect(savedTomato.title, 'Tomato');
    expect(savedTomato.quantity, 2);
    expect(savedTomato.unit, 'lbs');
    expect(savedTomato.category, 'Produce');

    final yogurts = buildQuickAddSuggestions(
      rawQuery: 'Costco yog',
      personal: const [],
      dictionary: dictionary,
      overrides: const {},
      knownStores: const ['Costco'],
      shoppingList: true,
    );
    final yogurt = yogurts.first;
    expect(yogurt.title, 'Yogurt');
    expect(yogurt.store, 'Costco');

    final aldi = buildQuickAddSuggestions(
      rawQuery: '2% Milk from Aldi',
      personal: const [],
      dictionary: const {'2% milk': 'Dairy & Eggs'},
      overrides: const {},
      knownStores: const ['Costco'],
      shoppingList: true,
    );
    expect(aldi.single.title, '2% Milk');
    expect(aldi.single.store, 'Aldi');
    expect(aldi.single.tags, isEmpty);
    final savedYogurt = resolveShoppingInput(
      rawTitle: yogurt.title,
      tags: yogurt.tags,
      store: yogurt.store,
      category: yogurt.category,
      quantity: yogurt.quantity,
      unit: yogurt.unit,
      shoppingList: true,
      categoryManuallyChosen: yogurt.keepCategory,
      storeManuallyChosen: false,
      knownStores: const ['Costco'],
      fallbackAisle: 'Everything Else',
      overrides: const {},
      dictionary: dictionary,
    );
    expect(savedYogurt.title, 'Yogurt');
    expect(savedYogurt.store, 'Costco');
    expect(savedYogurt.category, 'Dairy & Eggs');
  });

  test('an override aisle is shown, and a custom aisle survives the tap', () {
    const dictionary = {'tomato': 'Produce'};
    final overridden = buildQuickAddSuggestions(
      rawQuery: 'tom',
      personal: const [],
      dictionary: dictionary,
      overrides: const {'tomato': 'Frozen'},
      knownStores: const [],
      shoppingList: true,
    );
    expect(overridden.first.title, 'Tomato');
    expect(overridden.first.category, 'Frozen');
    expect(overridden.first.keepCategory, isFalse);
    final savedOverride = resolveShoppingInput(
      rawTitle: overridden.first.title,
      tags: overridden.first.tags,
      store: overridden.first.store,
      category: overridden.first.category,
      quantity: overridden.first.quantity,
      unit: overridden.first.unit,
      shoppingList: true,
      categoryManuallyChosen: overridden.first.keepCategory,
      storeManuallyChosen: false,
      knownStores: const [],
      fallbackAisle: 'Everything Else',
      overrides: const {'tomato': 'Frozen'},
      dictionary: dictionary,
    );
    expect(savedOverride.category, 'Frozen');

    final personal = suggestionItemsFromList([
      ListItem(id: 'soup', title: 'Grandma Soup', category: 'Family Recipes', type: 'Any'),
    ]);
    final custom = buildQuickAddSuggestions(
      rawQuery: 'gra',
      personal: personal,
      dictionary: dictionary,
      overrides: const {},
      knownStores: const [],
      shoppingList: true,
    );
    expect(custom.single.title, 'Grandma Soup');
    expect(custom.single.category, 'Family Recipes');
    expect(custom.single.keepCategory, isTrue);
    final savedCustom = resolveShoppingInput(
      rawTitle: custom.single.title,
      tags: custom.single.tags,
      store: custom.single.store,
      category: custom.single.category,
      quantity: custom.single.quantity,
      unit: custom.single.unit,
      shoppingList: true,
      categoryManuallyChosen: custom.single.keepCategory,
      storeManuallyChosen: false,
      knownStores: const [],
      fallbackAisle: 'Everything Else',
      overrides: const {},
      dictionary: dictionary,
    );
    expect(savedCustom.category, 'Family Recipes');
  });

  test('dictionary suggestions stay off a non-shopping list', () {
    final personal = suggestionItemsFromList([
      ListItem(id: 'boots', title: 'Pack boots', category: 'Clothes', type: 'Any'),
    ]);
    const dictionary = {'tomato': 'Produce', 'pack': 'Home & Kitchen'};

    final tomatoes = buildQuickAddSuggestions(
      rawQuery: 'tom',
      personal: personal,
      dictionary: dictionary,
      overrides: const {'tomato': 'Frozen'},
      knownStores: const [],
      shoppingList: false,
    );
    expect(tomatoes, isEmpty);

    final boots = buildQuickAddSuggestions(
      rawQuery: 'pac',
      personal: personal,
      dictionary: dictionary,
      overrides: const {'tomato': 'Frozen'},
      knownStores: const [],
      shoppingList: false,
    );
    expect(boots.map((item) => item.title), ['Pack boots']);
    expect(boots.single.category, 'Clothes');
  });
}
