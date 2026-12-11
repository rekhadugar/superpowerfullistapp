import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/canonical_aisles.dart';
import 'package:listicle_v2/engine/dictionary_key.dart';
import 'package:listicle_v2/engine/item_parser.dart';
import 'package:listicle_v2/engine/quantity_format.dart';
import 'package:listicle_v2/engine/shopping_resolution.dart';
import 'package:listicle_v2/models/settings_models.dart';
import 'package:listicle_v2/services/category_override_store.dart';

void main() {
  const stores = ['Any', 'Costco', 'Target', 'Walmart'];

  ShoppingResolution resolve(
    String title, {
    bool shoppingList = true,
    bool categoryManuallyChosen = false,
    bool storeManuallyChosen = false,
    String store = 'Any',
    String category = 'Everything Else',
    double quantity = 0,
    String unit = 'pcs',
    List<String> tags = const [],
    String fallback = 'Pantry & Dry Goods',
    Map<String, String> overrides = const {},
    Map<String, String> dictionary = const {'tomato': 'Produce', 'yogurt': 'Dairy & Eggs', 'milk': 'Dairy & Eggs'},
    List<String>? knownStores,
  }) {
    return resolveShoppingInput(
      rawTitle: title,
      tags: tags,
      store: store,
      category: category,
      quantity: quantity,
      unit: unit,
      shoppingList: shoppingList,
      categoryManuallyChosen: categoryManuallyChosen,
      storeManuallyChosen: storeManuallyChosen,
      knownStores: knownStores ?? stores,
      fallbackAisle: fallback,
      overrides: overrides,
      dictionary: dictionary,
    );
  }

  test('quantities and units are extracted, and product numbers stay', () {
    final tomatoes = parseShoppingInput('2.5 lbs Roma Tomatoes');
    expect(tomatoes.title, 'Roma Tomatoes');
    expect(tomatoes.quantity, 2.5);
    expect(tomatoes.unit, 'lbs');

    final milk = parseShoppingInput('2% Milk');
    expect(milk.title, '2% Milk');
    expect(milk.quantity, isNull);

    expect(parseShoppingInput('PlayStation 5').title, 'PlayStation 5');
    expect(parseShoppingInput('PlayStation 5').quantity, isNull);
    expect(parseShoppingInput('7-Up').title, '7-Up');
    expect(parseShoppingInput('WD-40').title, 'WD-40');
    expect(parseShoppingInput('3-pack USB-C cables').title, 'USB-C cables');
    expect(parseShoppingInput('3-pack USB-C cables').quantity, 3);
    expect(parseShoppingInput('3-pack USB-C cables').unit, 'pk');
    expect(formatQuantity(2), '2');
    expect(formatQuantity(2.5), '2.5');
    expect(dictionaryKey('2% Milk'), '2% milk');
  });

  test('a spelled unit stays the unit and of stays out of the title', () {
    final kesar = parseShoppingInput('100 grams of Kesar');
    expect(kesar.title, 'Kesar');
    expect(kesar.quantity, 100);
    expect(kesar.unit, 'grams');

    final singular = parseShoppingInput('100 gram Kesar');
    expect(singular.title, 'Kesar');
    expect(singular.unit, 'grams');

    final glued = parseShoppingInput('100g Kesar');
    expect(glued.title, 'Kesar');
    expect(glued.quantity, 100);
    expect(glued.unit, 'g');

    final stuck = parseShoppingInput('100grams of Kesar');
    expect(stuck.title, 'Kesar');
    expect(stuck.unit, 'grams');

    final apples = parseShoppingInput('2 lbs of apples');
    expect(apples.title, 'apples');
    expect(apples.quantity, 2);
    expect(apples.unit, 'lbs');

    final pounds = parseShoppingInput('2 pounds of apples');
    expect(pounds.title, 'apples');
    expect(pounds.unit, 'lbs');

    final tartar = parseShoppingInput('100 grams of cream of tartar');
    expect(tartar.title, 'cream of tartar');
    expect(tartar.unit, 'grams');

    final gallon = parseShoppingInput('1 gallon of milk');
    expect(gallon.title, 'milk');
    expect(gallon.quantity, 1);
    expect(gallon.unit, 'gallon');

    final spoon = parseShoppingInput('1 tablespoon vanilla');
    expect(spoon.title, 'vanilla');
    expect(spoon.unit, 'tbsp');

    final kilos = parseShoppingInput('2 kilograms of rice');
    expect(kilos.title, 'rice');
    expect(kilos.unit, 'kg');

    final trailing = parseShoppingInput('Kesar 100 grams');
    expect(trailing.title, 'Kesar');
    expect(trailing.quantity, 100);
    expect(trailing.unit, 'grams');

    final counted = resolve('100 Kesar');
    expect(counted.title, 'Kesar');
    expect(counted.quantity, 100);
    expect(counted.unit, 'pcs');

    final saved = resolve('100 grams of Kesar');
    expect(saved.title, 'Kesar');
    expect(saved.quantity, 100);
    expect(saved.unit, 'grams');

    expect(parseShoppingInput('2% Milk').title, '2% Milk');
    expect(parseShoppingInput('3M Command strips').title, '3M Command strips');
    expect(parseShoppingInput('10 ft USB-C cable').title, '10 ft USB-C cable');
    expect(parseShoppingInput('5-hour Energy').title, '5-hour Energy');
    expect(parseShoppingInput('PlayStation 5').quantity, isNull);
    expect(parseShoppingInput('1000 Island dressing').quantity, isNull);
  });

  test('a second measurement is kept as a tag', () {
    final nic = parseShoppingInput('Naked Watermelon Ice Salt Nic 25 mg 3 pack');
    expect(nic.title, 'Naked Watermelon Ice Salt Nic');
    expect(nic.quantity, 3);
    expect(nic.unit, 'pk');
    expect(nic.tags, ['25 mg']);

    final glued = parseShoppingInput('Naked Watermelon Ice Salt Nic 25mg 3 pack');
    expect(glued.title, 'Naked Watermelon Ice Salt Nic');
    expect(glued.quantity, 3);
    expect(glued.unit, 'pk');
    expect(glued.tags, ['25 mg']);

    final saved = resolve('Naked Watermelon Ice Salt Nic 25 mg 3 pack');
    expect(saved.title, 'Naked Watermelon Ice Salt Nic');
    expect(saved.quantity, 3);
    expect(saved.unit, 'pk');
    expect(saved.tags, ['25 mg']);

    final only = parseShoppingInput('100 grams of Kesar');
    expect(only.tags, isEmpty);
    expect(only.title, 'Kesar');
    expect(only.unit, 'grams');
  });

  test('a measurement in the middle is a tag and disagreeing aisles miss', () {
    final pod = parseShoppingInput('Pod Juice 35 mg Strawberry Icecream Salt Nic 5 Packs');
    expect(pod.title, 'Pod Juice Strawberry Icecream Salt Nic');
    expect(pod.quantity, 5);
    expect(pod.unit, 'pk');
    expect(pod.tags, ['35 mg']);

    final glued = parseShoppingInput('Pod Juice 35mg Strawberry Icecream Salt Nic 5 Packs');
    expect(glued.title, 'Pod Juice Strawberry Icecream Salt Nic');
    expect(glued.tags, ['35 mg']);
    expect(glued.unit, 'pk');

    final weights = parseShoppingInput('2 lbs 16 oz steak');
    expect(weights.title, 'steak');
    expect(weights.quantity, 2);
    expect(weights.unit, 'lbs');
    expect(weights.tags, ['16 oz']);

    const dictionary = {
      'juice': 'Beverages',
      'strawberry': 'Produce',
      'salt': 'Condiments & Spices',
      'spinach': 'Produce',
      'banana': 'Produce',
      'apple': 'Produce',
      'apple juice': 'Beverages',
    };
    final aisle = resolve(
      'Pod Juice 35 mg Strawberry Icecream Salt Nic 5 Packs',
      dictionary: dictionary,
      fallback: 'Everything Else',
    );
    expect(aisle.title, 'Pod Juice Strawberry Icecream Salt Nic');
    expect(aisle.quantity, 5);
    expect(aisle.unit, 'pk');
    expect(aisle.tags, ['35 mg']);
    expect(aisle.category, 'Everything Else');
    expect(aisle.categorizationSource, 'fallback_miss');

    final agreed = resolve('strawberry banana', dictionary: dictionary);
    expect(agreed.category, 'Produce');
    expect(agreed.categorizationSource, 'dictionary');

    final phrase = resolve('fresh apple juice', dictionary: dictionary);
    expect(phrase.title, 'fresh apple juice');
    expect(phrase.category, 'Beverages');

    final one = resolve('organic spinach', dictionary: dictionary);
    expect(one.category, 'Produce');
  });

  test('stores and tags are extracted, and a manual pill is kept on edit', () {
    final costco = resolve('Costco Yogurt');
    expect(costco.title, 'Yogurt');
    expect(costco.store, 'Costco');
    expect(costco.category, 'Dairy & Eggs');

    final fromStore = resolve('Yogurt from Costco');
    expect(fromStore.title, 'Yogurt');
    expect(fromStore.store, 'Costco');

    final note = resolve('Milk from the back (organic)');
    expect(note.title, 'Milk');
    expect(note.store, 'Any');
    expect(note.tags, ['organic', 'the back']);

    final dated = resolve('Eggs by Friday');
    expect(dated.title, 'Eggs');
    expect(dated.tags, ['by Friday']);

    final manualStore = resolve(
      'Costco Yogurt',
      store: 'Target',
      storeManuallyChosen: true,
    );
    expect(manualStore.store, 'Target');
    expect(manualStore.title, 'Yogurt');

    final manualCategory = resolve(
      '2.5 lbs Roma Tomatoes',
      category: 'Frozen',
      categoryManuallyChosen: true,
      quantity: 1,
      unit: 'box',
    );
    expect(manualCategory.title, 'Roma Tomatoes');
    expect(manualCategory.quantity, 2.5);
    expect(manualCategory.unit, 'lbs');
    expect(manualCategory.category, 'Frozen');
    expect(manualCategory.categorizationSource, 'manual');
    expect(manualCategory.overrideKey, 'roma tomato');

    final editedNameOnly = resolve(
      'Roma Tomatoes',
      quantity: 4,
      unit: 'bag',
      store: 'Walmart',
    );
    expect(editedNameOnly.quantity, 4);
    expect(editedNameOnly.unit, 'bag');
    expect(editedNameOnly.store, 'Walmart');
  });

  test('a store matches in the middle, with or without an apostrophe', () {
    const grocery = ["Any", "Woodman's", "Trader Joe's", 'Costco', 'Target'];
    const dictionary = {
      'tomato': 'Produce',
      'yogurt': 'Dairy & Eggs',
      'milk': 'Dairy & Eggs',
      'bread': 'Bakery & Bread',
    };

    ShoppingResolution woodman(String title, {bool storeManuallyChosen = false, String store = 'Any'}) {
      return resolve(
        title,
        knownStores: grocery,
        dictionary: dictionary,
        storeManuallyChosen: storeManuallyChosen,
        store: store,
      );
    }

    final straight = woodman("Bread Woodman's Only and Gluten Free");
    expect(straight.title, 'Bread');
    expect(straight.store, "Woodman's");
    expect(straight.tags, ['Gluten Free']);
    expect(straight.category, 'Bakery & Bread');

    final curly = woodman('Bread Woodman\u2019s Only and Gluten Free');
    expect(curly.title, 'Bread');
    expect(curly.store, "Woodman's");
    expect(curly.tags, ['Gluten Free']);

    final missing = woodman('Bread Woodmans Only and Gluten Free');
    expect(missing.title, 'Bread');
    expect(missing.store, "Woodman's");
    expect(missing.tags, ['Gluten Free']);

    final trader = woodman("Milk Trader Joe's");
    expect(trader.title, 'Milk');
    expect(trader.store, "Trader Joe's");

    final onlyStore = woodman("Woodman's");
    expect(onlyStore.title, "Woodman's");
    expect(onlyStore.store, 'Any');

    final embedded = woodman('Targeted yogurt');
    expect(embedded.store, 'Any');
    expect(embedded.title, 'Targeted yogurt');

    final manual = woodman(
      "Bread Woodman's Only and Gluten Free",
      store: 'Target',
      storeManuallyChosen: true,
    );
    expect(manual.store, 'Target');
    expect(manual.title, 'Bread');
    expect(manual.tags, ['Gluten Free']);
  });

  test('dictionary phrases and ambiguous stores stay in the title', () {
    const grocery = ['Any', 'Sprouts', 'Apple', 'Giant', 'Pie', 'Target', "Woodman's"];
    const dictionary = {
      'sprout': 'Produce',
      'brussel sprout': 'Produce',
      'bean sprout': 'Produce',
      'apple': 'Produce',
      'apple juice': 'Beverages',
      'apple pie': 'Bakery & Bread',
      'giant': 'Snacks',
      'giant marshmallow': 'Snacks',
      'target': 'Household',
      'bread': 'Bakery & Bread',
      'milk': 'Dairy & Eggs',
      'yogurt': 'Dairy & Eggs',
    };

    ShoppingResolution shop(String title) {
      return resolve(title, knownStores: grocery, dictionary: dictionary);
    }

    final sprouts = shop('Brussels sprouts');
    expect(sprouts.title, 'Brussels sprouts');
    expect(sprouts.store, 'Any');

    final beans = shop('Bean sprouts');
    expect(beans.title, 'Bean sprouts');
    expect(beans.store, 'Any');

    final juice = shop('Apple juice');
    expect(juice.title, 'Apple juice');
    expect(juice.store, 'Any');

    final pie = shop('Apple pie');
    expect(pie.title, 'Apple pie');
    expect(pie.store, 'Any');

    final marshmallows = shop('Giant marshmallows');
    expect(marshmallows.title, 'Giant marshmallows');
    expect(marshmallows.store, 'Any');

    final bareTarget = shop('Target yogurt');
    expect(bareTarget.title, 'Target yogurt');
    expect(bareTarget.store, 'Any');

    final fromSprouts = shop('Milk from Sprouts');
    expect(fromSprouts.title, 'Milk');
    expect(fromSprouts.store, 'Sprouts');
    expect(fromSprouts.category, 'Dairy & Eggs');

    final fromTarget = shop('Yogurt from Target');
    expect(fromTarget.title, 'Yogurt');
    expect(fromTarget.store, 'Target');

    final cuedInside = shop('Brussels sprouts from Sprouts');
    expect(cuedInside.title, 'Brussels sprouts');
    expect(cuedInside.store, 'Sprouts');
  });

  test('a catalog chain is the store when the list has not saved it', () {
    final aldi = resolve('2% Milk from Aldi');
    expect(aldi.title, '2% Milk');
    expect(aldi.store, 'Aldi');
    expect(aldi.tags, isEmpty);
    expect(aldi.category, 'Dairy & Eggs');

    final leading = resolve('Aldi 2% Milk');
    expect(leading.title, '2% Milk');
    expect(leading.store, 'Aldi');
    expect(leading.tags, isEmpty);

    final beforeDictionary = resolve(
      'Brussels sprouts',
      knownStores: const ['Any', 'Costco'],
      dictionary: const {},
    );
    expect(beforeDictionary.title, 'Brussels sprouts');
    expect(beforeDictionary.store, 'Any');

    final cuedBeforeDictionary = resolve('Milk from Aldi', dictionary: const {});
    expect(cuedBeforeDictionary.title, 'Milk');
    expect(cuedBeforeDictionary.store, 'Aldi');
    expect(cuedBeforeDictionary.tags, isEmpty);

    final savedSpelling = resolve(
      '2% Milk from Aldi',
      knownStores: const ['Any', 'ALDI'],
    );
    expect(savedSpelling.store, 'ALDI');
    expect(savedSpelling.tags, isEmpty);

    final sproutsOnlyInCatalog = resolve(
      'Brussels sprouts',
      knownStores: const ['Any', 'Costco'],
      dictionary: const {'sprout': 'Produce', 'brussel sprout': 'Produce'},
    );
    expect(sproutsOnlyInCatalog.title, 'Brussels sprouts');
    expect(sproutsOnlyInCatalog.store, 'Any');

    final fromCatalog = resolve(
      'Milk from Sprouts',
      knownStores: const ['Any', 'Costco'],
      dictionary: const {'sprout': 'Produce', 'milk': 'Dairy & Eggs'},
    );
    expect(fromCatalog.title, 'Milk');
    expect(fromCatalog.store, 'Sprouts');
    expect(fromCatalog.tags, isEmpty);
  });

  test('gibberish skips the dictionary and uses the fallback aisle', () {
    final smash = resolve('asdfghjkl', dictionary: const {'asdfghjkl': 'Produce'});
    expect(smash.category, 'Pantry & Dry Goods');
    expect(smash.categorizationSource, 'fallback_gibberish');

    expect(resolve('12345').categorizationSource, 'fallback_gibberish');
    expect(resolve('???').categorizationSource, 'fallback_gibberish');
    expect(resolve('x9k2m8p').categorizationSource, 'fallback_gibberish');
    expect(resolve('aaaaaa').categorizationSource, 'fallback_gibberish');

    final unset = resolve('asdfghjkl', fallback: '');
    expect(unset.category, 'Everything Else');
  });

  test('a Tier 1 override beats the dictionary, and a missing dictionary falls back', () {
    final override = resolve(
      'Roma Tomatoes',
      overrides: const {'roma tomato': 'Frozen'},
    );
    expect(override.category, 'Frozen');
    expect(override.categorizationSource, 'override');

    final dictionary = resolve('organic honeycrisp tomato');
    expect(dictionary.category, 'Produce');
    expect(dictionary.categorizationSource, 'dictionary');

    final missing = resolve('USB cable', dictionary: const {});
    expect(missing.category, 'Pantry & Dry Goods');
    expect(missing.categorizationSource, 'fallback_miss');

    final tasks = resolve('2 lbs Milk', shoppingList: false, category: 'Inbox');
    expect(tasks.title, '2 lbs Milk');
    expect(tasks.category, 'Inbox');
    expect(tasks.categorizationSource, isNull);
  });

  test('existing shopping aisles gain the canonical list without dropping Dairy', () {
    final merged = mergeMissingCanonicalAisles([
      GroupConfig(id: 'c1', name: 'Produce'),
      GroupConfig(id: 'c2', name: 'Dairy'),
      GroupConfig(id: 'mine', name: 'Camping'),
      GroupConfig(id: 'default_c1', name: 'Everything Else', isLocked: true),
    ]);
    expect(merged.first.name, 'Produce');
    expect(merged.map((group) => group.name), contains('Dairy'));
    expect(merged.map((group) => group.name), contains('Dairy & Eggs'));
    expect(merged.map((group) => group.name), contains('Camping'));
    expect(merged.last.name, 'Everything Else');
    expect(merged.last.isLocked, isTrue);
    expect(
      merged.where((group) => group.name == 'Produce').length,
      1,
    );
    expect(categorySurvivesSettingsSync('Meat & Seafood', const ['Produce']), isTrue);
    expect(categorySurvivesSettingsSync('Camping', const ['Produce', 'Camping']), isTrue);
    expect(categorySurvivesSettingsSync('Old Aisle', const ['Produce']), isFalse);
  });

  test('a local override survives an empty snapshot until the write is confirmed', () {
    final merged = mergeOverrideSnapshot(
      local: const {'tomato': 'Frozen'},
      remote: const {},
      pending: const {'milk': 'Dairy & Eggs'},
    );
    expect(merged['tomato'], 'Frozen');
    expect(merged['milk'], 'Dairy & Eggs');

    final remoteWins = mergeOverrideSnapshot(
      local: const {'tomato': 'Frozen'},
      remote: const {'tomato': 'Produce'},
      pending: const {},
    );
    expect(remoteWins['tomato'], 'Produce');
  });
}
