import 'package:flutter_test/flutter_test.dart';

import '../scripts/taxonomy/aisle_vote.dart';
import '../scripts/taxonomy/canonical_aisles.dart';
import '../scripts/taxonomy/dictionary_key.dart';
import '../scripts/taxonomy/taxonomy_path_aisle.dart';
import '../scripts/taxonomy/usda_aisle.dart';

void main() {
  test('canonical aisles are the confirmed 22 in section order', () {
    expect(canonicalAisles, [
      'Produce',
      'Dairy & Eggs',
      'Meat & Seafood',
      'Bakery & Bread',
      'Pantry & Dry Goods',
      'Canned & Jarred',
      'Condiments & Spices',
      'Breakfast & Cereal',
      'Snacks & Sweets',
      'Beverages',
      'Frozen',
      'Deli & Prepared Foods',
      'Baby & Toddler',
      'Household & Cleaning',
      'Personal Care & Beauty',
      'Health & Pharmacy',
      'Pet Supplies',
      'Electronics & Tech',
      'Clothing & Apparel',
      'Hardware & Home Improvement',
      'Home & Kitchen',
      'Everything Else',
    ]);
    expect(dictionaryStoragePath, 'app_assets/categorization/item_dictionary_v2.json.gz');
  });

  test('dictionary keys keep percentages and drop empty or symbol-only names', () {
    expect(dictionaryKey('2% Milk'), '2% milk');
    expect(dictionaryKey('Breads & Buns'), 'bread and bun');
    expect(dictionaryKey('tomatoes'), 'tomato');
    expect(dictionaryKey('berries'), 'berry');
    expect(dictionaryKey('hummus'), 'hummus');
    expect(dictionaryKey('oats'), 'oats');
    expect(dictionaryKey('jeans'), 'jeans');
    expect(dictionaryKey('grits'), 'grits');
    expect(dictionaryKey('glasses'), 'glasses');
    expect(dictionaryKey('asparagus'), 'asparagus');
    expect(dictionaryKey('couscous'), 'couscous');
    expect(dictionaryKey('peaches'), 'peach');
    expect(dictionaryKey('dishes'), 'dish');
    expect(dictionaryKey('boxes'), 'box');
    expect(dictionaryKey('quiches'), 'quiche');
    expect(dictionaryKey('douches'), 'douche');
    expect(dictionaryKey('pickaxes'), 'pickaxe');
    expect(dictionaryKey('???'), '');
    expect(dictionaryKey('12345'), '');
    expect(dictionaryKey('a' * 81), '');
  });

  test('USDA names drop preparation words and a leading brand', () {
    expect(prepareUsdaName('Tomatoes, red, ripe, raw')!.key, 'tomato');
    expect(
      prepareUsdaName('Pillsbury, Cinnamon Rolls with Icing, refrigerated dough')!.key,
      'cinnamon roll with icing',
    );
    expect(
      prepareUsdaName('Chicken, broilers or fryers, breast, meat only, raw')!.key,
      'chicken',
    );
    expect(prepareUsdaName('Oranges, raw')!.key, 'orange');
    expect(prepareUsdaName('Oranges, juice, raw')!.key, 'orange juice');
    expect(prepareUsdaName('Waffles, frozen')!.key, 'waffle frozen');
  });

  test('USDA categories land on the canonical aisles', () {
    expect(usdaAisle('Dairy and Egg Products', 'Milk'), 'Dairy & Eggs');
    expect(usdaAisle('Fruits and Fruit Juices', 'Oranges'), 'Produce');
    expect(usdaAisle('Fruits and Fruit Juices', 'Oranges juice'), 'Beverages');
    expect(usdaAisle('Baby Foods', 'Infant formula'), 'Baby & Toddler');
    expect(usdaAisle('Baked Products', 'Bread'), 'Bakery & Bread');
    expect(usdaAisle('Baked Products', 'Cookies'), 'Snacks & Sweets');
    expect(usdaAisle('Beef Products', 'Beef'), 'Meat & Seafood');
    expect(usdaAisle('Breakfast Cereals', 'Oats'), 'Breakfast & Cereal');
    expect(usdaAisle('Spices and Herbs', 'Cinnamon'), 'Condiments & Spices');
    expect(usdaAisle('Soups, Sauces, and Gravies', 'Chicken soup'), 'Canned & Jarred');
    expect(usdaAisle('Soups, Sauces, and Gravies', 'Tomato sauce'), 'Condiments & Spices');
    expect(usdaAisle('Snacks', 'Potato chips'), 'Snacks & Sweets');
    expect(usdaAisle('Meals, Entrees, and Side Dishes', 'Waffles frozen'), 'Frozen');
    expect(usdaAisle('Vegetables and Vegetable Products', 'Tomatoes canned'), 'Canned & Jarred');
    expect(isSkippedUsdaCategory('Quality Control Materials'), isTrue);
    expect(usdaAisle('Quality Control Materials', 'Standard'), isNull);
    expect(usdaAisle('Branded Food Products Database', 'Mystery box'), isNull);
  });

  test('Shopify and Google paths map by vertical and leaf', () {
    expect(
      taxonomyAisle('Animals & Pet Supplies > Pet Supplies > Dog Food'),
      'Pet Supplies',
    );
    expect(
      taxonomyAisle('Electronics > Electronics Accessories > Cables > USB Cables'),
      'Electronics & Tech',
    );
    expect(
      taxonomyAisle('Apparel & Accessories > Clothing > Dresses'),
      'Clothing & Apparel',
    );
    expect(
      taxonomyAisle('Hardware > Tools > Drills'),
      'Hardware & Home Improvement',
    );
    expect(
      taxonomyAisle('Health & Beauty > Health Care > First Aid > Bandages'),
      'Health & Pharmacy',
    );
    expect(
      taxonomyAisle('Health & Beauty > Personal Care > Hair Care > Shampoo'),
      'Personal Care & Beauty',
    );
    expect(
      taxonomyAisle('Home & Garden > Household Supplies > Cleaning Supplies'),
      'Household & Cleaning',
    );
    expect(
      taxonomyAisle('Home & Garden > Kitchen & Dining > Cookware'),
      'Home & Kitchen',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Bakery > Cookies'),
      'Snacks & Sweets',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Bakery > Breads & Buns'),
      'Bakery & Bread',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Dairy Products > Yogurt'),
      'Dairy & Eggs',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Beverages > Buttermilk'),
      'Dairy & Eggs',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Beverages > Alcoholic Beverages > Beer'),
      'Beverages',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Fruits & Vegetables'),
      'Produce',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Frozen Desserts & Novelties'),
      'Frozen',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Soups & Broths'),
      'Canned & Jarred',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Seasonings & Spices'),
      'Condiments & Spices',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Grains, Rice & Cereal > Rice'),
      'Pantry & Dry Goods',
    );
    expect(
      taxonomyAisle('Food, Beverages & Tobacco > Food Items > Prepared Foods'),
      'Deli & Prepared Foods',
    );
    expect(
      taxonomyAisle('Baby & Toddler > Nursing & Feeding > Baby Food'),
      'Baby & Toddler',
    );
    expect(taxonomyAisle('Food, Beverages & Tobacco > Tobacco > Cigarettes'), isNull);
    expect(taxonomyAisle('Toys & Games > Games > Board Games'), isNull);
    expect(taxonomyAisle('Sporting Goods > Athletics > Soccer'), isNull);
  });

  test('the majority aisle wins, and a tie follows canonical order', () {
    expect(
      winningAisle({'Pantry & Dry Goods': 1, 'Meat & Seafood': 40}),
      'Meat & Seafood',
    );
    expect(
      winningAisle({'Pet Supplies': 2, 'Personal Care & Beauty': 2}),
      'Personal Care & Beauty',
    );
  });
}
