export 'package:listicle_v2/engine/dictionary_key.dart';
import 'package:listicle_v2/engine/dictionary_key.dart';

class PreparedUsda {
  final String name;
  final String key;

  const PreparedUsda({required this.name, required this.key});
}

/// Cleans one USDA description into a shopping name.
///
/// Comma segments that are only preparation or color words are dropped.
/// A one-word leading brand is replaced by the product name that follows it.
/// A form word such as `canned` or `juice` is kept on the name so it does not
/// collapse into the fresh food.
PreparedUsda? prepareUsdaName(String description) {
  final kept = <String>[];
  final forms = <String>[];

  for (final part in description.split(',')) {
    final trimmed = part.trim();
    if (trimmed.isEmpty) continue;
    final words = _words(trimmed);
    if (words.isEmpty) continue;
    if (words.length == 1 && _formWords.contains(words.single)) {
      forms.add(words.single);
      continue;
    }
    if (words.every(_descriptorWords.contains)) continue;
    kept.add(trimmed);
  }

  if (kept.isEmpty) return null;

  var chosen = kept.first;
  if (_words(chosen).length == 1 &&
      !_foodNouns.contains(_words(chosen).first) &&
      kept.length > 1 &&
      _words(kept[1]).length >= 2 &&
      !(_words(kept[1]).every(_descriptorWords.contains))) {
    chosen = kept[1];
  }

  final display = forms.isEmpty ? chosen : '$chosen ${forms.first}';
  final key = dictionaryKey(display);
  if (key.isEmpty) return null;
  return PreparedUsda(name: display, key: key);
}

List<String> _words(String value) {
  return value
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9%]+'))
      .where((word) => word.isNotEmpty)
      .toList();
}

const Set<String> _formWords = {
  'canned',
  'jarred',
  'frozen',
  'dried',
  'juice',
};

const Set<String> _descriptorWords = {
  'raw',
  'unprepared',
  'cooked',
  'boiled',
  'fried',
  'roasted',
  'grilled',
  'baked',
  'broiled',
  'stewed',
  'fresh',
  'ripe',
  'unripe',
  'red',
  'green',
  'yellow',
  'orange',
  'purple',
  'white',
  'black',
  'nfs',
  'ns',
  'artificial',
  'flavor',
  'flavored',
  'artificially',
  'refrigerated',
  'dough',
  'salted',
  'unsalted',
  'with',
  'without',
  'salt',
  'added',
  'no',
  'not',
  'further',
  'specified',
  'as',
  'to',
  'form',
  'meat',
  'only',
  'skin',
  'bone',
  'bones',
  'boneless',
  'skinless',
  'separable',
  'lean',
  'fat',
  'trimmed',
  'breast',
  'thigh',
  'leg',
  'wing',
  'wings',
  'loin',
  'ground',
  'whole',
  'sliced',
  'diced',
  'chopped',
  'broilers',
  'broiler',
  'fryers',
  'fryer',
  'or',
  'and',
  'all',
  'grades',
  'grade',
  'choice',
  'select',
  'fluid',
  'lowfat',
  'nonfat',
  'reduced',
  'milkfat',
  'fortified',
  'enriched',
  'sweetened',
  'unsweetened',
  'plain',
  'commercial',
  'homemade',
  'drained',
  'solids',
  'liquids',
};

const Set<String> _foodNouns = {
  'apple',
  'apples',
  'banana',
  'bananas',
  'orange',
  'oranges',
  'grape',
  'grapes',
  'lemon',
  'lime',
  'peach',
  'peaches',
  'pear',
  'pears',
  'berry',
  'berries',
  'strawberry',
  'strawberries',
  'blueberry',
  'blueberries',
  'melon',
  'watermelon',
  'tomato',
  'tomatoes',
  'potato',
  'potatoes',
  'onion',
  'onions',
  'carrot',
  'carrots',
  'lettuce',
  'spinach',
  'broccoli',
  'cabbage',
  'pepper',
  'peppers',
  'corn',
  'peas',
  'bean',
  'beans',
  'rice',
  'pasta',
  'noodle',
  'noodles',
  'bread',
  'cereal',
  'oats',
  'wheat',
  'flour',
  'sugar',
  'honey',
  'salt',
  'oil',
  'butter',
  'cheese',
  'milk',
  'cream',
  'yogurt',
  'egg',
  'eggs',
  'chicken',
  'turkey',
  'duck',
  'beef',
  'pork',
  'lamb',
  'veal',
  'fish',
  'salmon',
  'tuna',
  'shrimp',
  'crab',
  'lobster',
  'soup',
  'sauce',
  'coffee',
  'tea',
  'juice',
  'water',
  'soda',
  'beer',
  'wine',
  'nut',
  'nuts',
  'almond',
  'almonds',
  'peanut',
  'peanuts',
  'walnut',
  'walnuts',
  'seed',
  'seeds',
  'tofu',
  'pizza',
  'ice',
  'snacks',
  'snack',
  'quinoa',
  'lentil',
  'lentils',
};
