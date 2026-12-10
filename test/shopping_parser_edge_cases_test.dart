import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/dictionary_key.dart';
import 'package:listicle_v2/engine/shopping_resolution.dart';

void main() {
  const stores = [
    'Any',
    'Costco',
    'Target',
    'Walmart',
    "Woodman's",
    'Sprouts',
    'Apple',
    'Giant',
    'Jewel',
    "Sam's",
    'Fresh Thyme',
  ];

  const dictionary = {
    'bread': 'Bakery & Bread',
    'thyme': 'Condiments & Spices',
    'yam': 'Produce',
    'apple': 'Produce',
    'sprout': 'Frozen',
    'chip': 'Snacks & Sweets',
    'paper towel': 'Home & Kitchen',
    'salsa': 'Condiments & Spices',
    'milk': 'Dairy & Eggs',
    'cheese': 'Dairy & Eggs',
    'cottage cheese': 'Dairy & Eggs',
    'yogurt': 'Dairy & Eggs',
    'half and half': 'Dairy & Eggs',
    'blueberry': 'Produce',
    'peach': 'Produce',
    'cranberry': 'Produce',
    'shampoo': 'Personal Care & Beauty',
    'spinach': 'Produce',
    'coconut oil': 'Pantry & Dry Goods',
    'almond milk': 'Beverages',
    'dog treat': 'Pet Supplies',
    'battery': 'Electronics & Tech',
    'cable': 'Electronics & Tech',
    'juice': 'Beverages',
    'baking soda': 'Beverages',
    'mask': 'Clothing & Apparel',
    'island': 'Home & Kitchen',
    'glass': 'Hardware & Home Improvement',
    'grit': 'Hardware & Home Improvement',
    'kale': 'Produce',
    'asparagus': 'Produce',
    'couscous': 'Pantry & Dry Goods',
  };

  ShoppingResolution shop(String title) {
    return resolveShoppingInput(
      rawTitle: title,
      tags: const [],
      store: 'Any',
      category: 'Everything Else',
      quantity: 0,
      unit: 'pcs',
      shoppingList: true,
      categoryManuallyChosen: false,
      storeManuallyChosen: false,
      knownStores: stores,
      fallbackAisle: 'Everything Else',
      overrides: const {},
      dictionary: dictionary,
    );
  }

  void check(
    String raw, {
    required String title,
    String store = 'Any',
    double quantity = 0,
    String unit = 'pcs',
    List<String> tags = const [],
    required String category,
    required String source,
  }) {
    final result = shop(raw);
    expect(result.title, title, reason: raw);
    expect(result.store, store, reason: raw);
    expect(result.quantity, quantity, reason: raw);
    expect(result.unit, unit, reason: raw);
    expect(result.tags, tags, reason: raw);
    expect(result.category, category, reason: raw);
    expect(result.categorizationSource, source, reason: raw);
  }

  test('singularizer keeps grits and glasses and fixes peaches', () {
    expect(dictionaryKey('Grits'), 'grits');
    expect(dictionaryKey('Glasses'), 'glasses');
    expect(dictionaryKey('Asparagus'), 'asparagus');
    expect(dictionaryKey('Couscous'), 'couscous');
    expect(dictionaryKey('Canned peaches'), 'canned peach');
    expect(dictionaryKey('boxes'), 'box');
    expect(dictionaryKey('dishes'), 'dish');
  });

  test('parenthetical store and guarded chain names', () {
    check(
      "Bread (Woodman's only)",
      title: 'Bread',
      store: "Woodman's",
      category: 'Bakery & Bread',
      source: 'dictionary',
    );
    check(
      'Costco sized trash bags',
      title: 'Costco sized trash bags',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'Fresh thyme',
      title: 'Fresh thyme',
      category: 'Condiments & Spices',
      source: 'dictionary',
    );
    check(
      'Jewel yams',
      title: 'yams',
      store: 'Jewel',
      category: 'Produce',
      source: 'dictionary',
    );
    check(
      'Apple Watch band only',
      title: 'Apple Watch band only',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'Giant tortilla chips only',
      title: 'Giant tortilla chips only',
      category: 'Snacks & Sweets',
      source: 'dictionary',
    );
    check(
      "Sam's Choice cola",
      title: "Sam's Choice cola",
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'Costco or Target paper towels',
      title: 'paper towels',
      tags: const ['Costco or Target'],
      category: 'Home & Kitchen',
      source: 'dictionary',
    );
    check(
      "Target's Good & Gather salsa",
      title: "Target's Good & Gather salsa",
      category: 'Condiments & Spices',
      source: 'dictionary',
    );
    check(
      'Sprouts organic milk',
      title: 'Sprouts organic milk',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
  });

  test('fractions, pack counts, and protected product numbers', () {
    check(
      '1/2 gallon milk',
      title: 'milk',
      quantity: 0.5,
      unit: 'gallon',
      category: 'Dairy & Eggs',
      source: 'dictionary',
    );
    check(
      '2 12-pack Diet Coke',
      title: '12-pack Diet Coke',
      quantity: 2,
      unit: '',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      '1000 Island dressing',
      title: '1000 Island dressing',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      '5-hour Energy',
      title: '5-hour Energy',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      '4-cheese ravioli',
      title: '4-cheese ravioli',
      category: 'Dairy & Eggs',
      source: 'dictionary',
    );
    check(
      '2x4 lumber',
      title: '2x4 lumber',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      '9x13 baking pan',
      title: '9x13 baking pan',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      '10 ft USB-C cable',
      title: '10 ft USB-C cable',
      category: 'Electronics & Tech',
      source: 'dictionary',
    );
    check(
      '3M Command strips',
      title: '3M Command strips',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      '16 oz cottage cheese x2',
      title: '16 oz cottage cheese',
      quantity: 2,
      unit: '',
      category: 'Dairy & Eggs',
      source: 'dictionary',
    );
  });

  test('aisle modifiers beat a single food word', () {
    check(
      'Frozen blueberries',
      title: 'Frozen blueberries',
      category: 'Frozen',
      source: 'dictionary',
    );
    check(
      'Canned peaches',
      title: 'Canned peaches',
      category: 'Canned & Jarred',
      source: 'dictionary',
    );
    check(
      'Dried cranberries',
      title: 'Dried cranberries',
      category: 'Pantry & Dry Goods',
      source: 'dictionary',
    );
    check(
      'Dog shampoo',
      title: 'Dog shampoo',
      category: 'Pet Supplies',
      source: 'dictionary',
    );
    check(
      'Baby spinach',
      title: 'Baby spinach',
      category: 'Produce',
      source: 'dictionary',
    );
    check(
      'Coconut oil',
      title: 'Coconut oil',
      category: 'Pantry & Dry Goods',
      source: 'dictionary',
    );
    check(
      'Almond milk',
      title: 'Almond milk',
      category: 'Beverages',
      source: 'dictionary',
    );
    check(
      'Peanut butter dog treats',
      title: 'Peanut butter dog treats',
      category: 'Pet Supplies',
      source: 'dictionary',
    );
    check(
      'AA batteries',
      title: 'AA batteries',
      category: 'Electronics & Tech',
      source: 'dictionary',
    );
    check(
      'Printer paper',
      title: 'Printer paper',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
  });

  test('compound titles, dates, and trailing only stay intact', () {
    check(
      'Mac and Cheese',
      title: 'Mac and Cheese',
      category: 'Dairy & Eggs',
      source: 'dictionary',
    );
    check(
      'Half and Half',
      title: 'Half and Half',
      category: 'Dairy & Eggs',
      source: 'dictionary',
    );
    check(
      'Head and Shoulders shampoo',
      title: 'Head and Shoulders shampoo',
      category: 'Personal Care & Beauty',
      source: 'dictionary',
    );
    check(
      'Salt and Vinegar chips',
      title: 'Salt and Vinegar chips',
      category: 'Snacks & Sweets',
      source: 'dictionary',
    );
    check(
      'Arm & Hammer baking soda',
      title: 'Arm & Hammer baking soda',
      category: 'Beverages',
      source: 'dictionary',
    );
    check(
      'Juice from concentrate',
      title: 'Juice from concentrate',
      category: 'Beverages',
      source: 'dictionary',
    );
    check(
      'Sun Chips',
      title: 'Sun Chips',
      category: 'Snacks & Sweets',
      source: 'dictionary',
    );
    check(
      'TGI Fridays frozen wings',
      title: 'TGI Fridays frozen wings',
      category: 'Frozen',
      source: 'dictionary',
    );
    check(
      'Bread only',
      title: 'Bread only',
      category: 'Bakery & Bread',
      source: 'dictionary',
    );
    check(
      'Chips and Salsa',
      title: 'Chips and Salsa',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
  });

  test('protected plurals and product codes are not gibberish', () {
    check(
      'Asparagus',
      title: 'Asparagus',
      category: 'Produce',
      source: 'dictionary',
    );
    check(
      'Couscous',
      title: 'Couscous',
      category: 'Pantry & Dry Goods',
      source: 'dictionary',
    );
    check(
      'Grits',
      title: 'Grits',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'Glasses',
      title: 'Glasses',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'HDMI 2.1',
      title: 'HDMI 2.1',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'WD-40',
      title: 'WD-40',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'N95 masks',
      title: 'N95 masks',
      category: 'Clothing & Apparel',
      source: 'dictionary',
    );
    check(
      'K-Cups',
      title: 'K-Cups',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'PS5',
      title: 'PS5',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      'Rhythm kale chips',
      title: 'Rhythm kale chips',
      category: 'Everything Else',
      source: 'fallback_miss',
    );
    check(
      '1% milk',
      title: '1% milk',
      category: 'Dairy & Eggs',
      source: 'dictionary',
    );
    check(
      '0% Greek yogurt',
      title: '0% Greek yogurt',
      category: 'Dairy & Eggs',
      source: 'dictionary',
    );
  });
}
