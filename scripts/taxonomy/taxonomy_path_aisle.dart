/// Maps one Shopify or Google category path to a canonical aisle.
///
/// [path] uses ` > ` between levels, which is how both taxonomies print a
/// category. Unmapped verticals (toys, sports, vehicles, office, media) return
/// null so they stay out of the dictionary.
String? taxonomyAisle(String path) {
  final segments = path
      .split('>')
      .map((segment) => segment.trim())
      .where((segment) => segment.isNotEmpty)
      .toList();
  if (segments.isEmpty) return null;

  final root = segments.first.toLowerCase();
  if (root.startsWith('animals') || root.contains('pet supplies')) {
    return 'Pet Supplies';
  }
  if (root.startsWith('apparel') || root.startsWith('luggage')) {
    return 'Clothing & Apparel';
  }
  if (root.startsWith('electronics') ||
      root.startsWith('cameras') ||
      root.startsWith('software')) {
    return 'Electronics & Tech';
  }
  if (root.startsWith('hardware')) return 'Hardware & Home Improvement';
  if (root.startsWith('furniture')) return 'Home & Kitchen';
  if (root.startsWith('baby')) return 'Baby & Toddler';
  if (root.startsWith('health')) return _health(segments);
  if (root.startsWith('home')) return _home(segments);
  if (root.startsWith('food')) return _food(segments);
  if (root.startsWith('business') &&
      _any(segments.skip(1), const ['tool', 'tools', 'hardware'])) {
    return 'Hardware & Home Improvement';
  }
  return null;
}

String _health(List<String> segments) {
  const medical = [
    'medicine',
    'medicines',
    'pharmacy',
    'vitamin',
    'vitamins',
    'supplement',
    'supplements',
    'medical',
    'healthcare',
  ];
  for (final segment in segments.reversed) {
    final lower = segment.toLowerCase();
    if (lower.contains('health care') || lower.contains('first aid') || _any([segment], medical)) {
      return 'Health & Pharmacy';
    }
  }
  return 'Personal Care & Beauty';
}

String _home(List<String> segments) {
  const household = [
    'cleaning',
    'cleaner',
    'cleaners',
    'laundry',
    'vacuum',
    'vacuums',
    'trash',
  ];
  const hardware = [
    'tool',
    'tools',
    'hardware',
    'plumbing',
    'paint',
    'lighting',
  ];
  for (final segment in segments.reversed) {
    if (_any([segment], household)) return 'Household & Cleaning';
    if (_any([segment], hardware)) return 'Hardware & Home Improvement';
  }
  return 'Home & Kitchen';
}

String? _food(List<String> segments) {
  final body = segments.skip(1).toList();
  if (_any(body, const ['tobacco', 'cigarette', 'cigarettes', 'cigar', 'cigars', 'vape'])) {
    return null;
  }

  final underBeverage = body.any((segment) {
    final lower = segment.toLowerCase();
    return _has(lower, const ['beverage', 'beverages', 'alcoholic']);
  });
  if (underBeverage) {
    for (final segment in body.reversed) {
      if (_dairy(segment) && !_meat(segment)) return 'Dairy & Eggs';
    }
    return 'Beverages';
  }

  for (final segment in body.reversed) {
    final aisle = _foodSegment(segment);
    if (aisle != null) return aisle;
  }
  return null;
}

String? _foodSegment(String segment) {
  final lower = segment.toLowerCase();
  if (lower.contains('ice cream') || _has(lower, const ['frozen'])) return 'Frozen';
  if (lower.contains('baby food') || _has(lower, const ['formula'])) {
    return 'Baby & Toddler';
  }
  if (_has(lower, const ['cereal', 'cereals', 'oatmeal', 'granola'])) {
    return 'Breakfast & Cereal';
  }
  if (_has(lower, const [
    'candy',
    'chocolate',
    'snack',
    'snacks',
    'cookie',
    'cookies',
    'chip',
    'chips',
    'popcorn',
    'fudge',
    'confection',
  ])) {
    return 'Snacks & Sweets';
  }
  if (_has(lower, const [
    'condiment',
    'condiments',
    'sauce',
    'sauces',
    'spice',
    'spices',
    'seasoning',
    'seasonings',
    'dressing',
    'dressings',
    'dip',
    'dips',
    'gravy',
  ])) {
    return 'Condiments & Spices';
  }
  if (_has(lower, const ['canned', 'jarred', 'soup', 'soups', 'broth', 'broths'])) {
    return 'Canned & Jarred';
  }
  if (_dairy(segment) && !_meat(segment)) return 'Dairy & Eggs';
  if (_meat(segment)) return 'Meat & Seafood';
  if (_has(lower, const ['deli', 'prepared'])) return 'Deli & Prepared Foods';
  if (_has(lower, const [
    'bakery',
    'bread',
    'breads',
    'bun',
    'buns',
    'bagel',
    'bagels',
    'pastry',
    'pastries',
    'tortilla',
    'tortillas',
    'muffin',
    'muffins',
    'donut',
    'donuts',
    'doughnut',
    'doughnuts',
    'cake',
    'cakes',
    'pie',
    'pies',
    'croissant',
    'croissants',
  ])) {
    return 'Bakery & Bread';
  }
  if (_has(lower, const ['juice', 'nectar', 'soda', 'coffee', 'tea', 'kombucha'])) {
    return 'Beverages';
  }
  if (_has(lower, const ['fruit', 'fruits', 'vegetable', 'vegetables', 'produce'])) {
    return 'Produce';
  }
  if (_has(lower, const [
    'grain',
    'grains',
    'rice',
    'pasta',
    'noodle',
    'noodles',
    'baking',
    'flour',
    'oil',
    'oils',
    'nut',
    'nuts',
    'seed',
    'seeds',
    'tofu',
    'soy',
    'bean',
    'beans',
    'legume',
    'legumes',
    'sugar',
    'vinegar',
  ])) {
    return 'Pantry & Dry Goods';
  }
  if (_has(lower, const [
    'beverage',
    'beverages',
    'drink',
    'drinks',
    'water',
    'beer',
    'wine',
    'liquor',
    'alcohol',
    'cider',
  ])) {
    return 'Beverages';
  }
  return null;
}

bool _dairy(String segment) {
  return _has(segment.toLowerCase(), const [
    'dairy',
    'cheese',
    'yogurt',
    'yoghurt',
    'milk',
    'buttermilk',
    'butter',
    'cream',
    'egg',
    'eggs',
    'ghee',
    'lassi',
  ]);
}

bool _meat(String segment) {
  return _has(segment.toLowerCase(), const [
    'meat',
    'seafood',
    'fish',
    'poultry',
    'beef',
    'pork',
    'lamb',
    'bacon',
    'sausage',
    'sausages',
  ]);
}

bool _any(Iterable<String> segments, List<String> words) {
  for (final segment in segments) {
    if (_has(segment.toLowerCase(), words)) return true;
  }
  return false;
}

bool _has(String lowerSegment, List<String> words) {
  final tokens = lowerSegment
      .split(RegExp(r'[^a-z0-9%]+'))
      .where((word) => word.isNotEmpty)
      .toSet();
  for (final word in words) {
    if (tokens.contains(word)) return true;
  }
  return false;
}
