class ParsedShoppingInput {
  final String title;
  final double? quantity;
  final String? unit;
  final String? store;
  final List<String> tags;
  final bool gibberish;

  const ParsedShoppingInput({
    required this.title,
    required this.quantity,
    required this.unit,
    required this.store,
    required this.tags,
    required this.gibberish,
  });
}

const Set<String> _units = {
  'lb',
  'lbs',
  'oz',
  'ounce',
  'ounces',
  'gal',
  'gallon',
  'gallons',
  'g',
  'kg',
  'mg',
  'ml',
  'l',
  'liter',
  'liters',
  'litre',
  'litres',
  'pk',
  'pack',
  'packs',
  'pcs',
  'pc',
  'ct',
  'count',
  'dozen',
  'bag',
  'bags',
  'box',
  'boxes',
  'can',
  'cans',
  'bottle',
  'bottles',
  'bunch',
  'bunches',
  'jar',
  'jars',
  'carton',
  'cartons',
  'roll',
  'rolls',
  'pair',
  'pairs',
  'pint',
  'pints',
  'quart',
  'quarts',
};

final RegExp _leadingQuantity = RegExp(
  r'^(\d+(?:\.\d+)?)(?:\s*-\s*|\s+)([A-Za-z]+)\b[\s-]*',
);
final RegExp _leadingCount = RegExp(r'^(\d+(?:\.\d+)?)\s+(?=\S)');
final RegExp _trailingQuantity = RegExp(
  r'(?:^|\s)(\d+(?:\.\d+)?)(?:\s*-\s*|\s+)([A-Za-z]+)\s*$',
);
final RegExp _parens = RegExp(r'\(([^)]*)\)');
final RegExp _dateClause = RegExp(
  r'\b(?:exp(?:iry|ires)?|best by|use by|on|by)\s+(\d{1,2}[/-]\d{1,2}(?:[/-]\d{2,4})?|(?:mon|tue|wed|thu|fri|sat|sun)[a-z]*|today|tomorrow)\b',
  caseSensitive: false,
);
final RegExp _bareDate = RegExp(r'\b\d{1,2}[/-]\d{1,2}(?:[/-]\d{2,4})?\b');
final RegExp _fromAt = RegExp(r'\b(?:from|at)\s+(.+)$', caseSensitive: false);

/// Pulls quantity, unit, store, and tags out of a shopping name.
///
/// Product numbers stay in the title: `2% Milk`, `PlayStation 5`, `7-Up`, `WD-40`.
ParsedShoppingInput parseShoppingInput(String raw, {List<String> knownStores = const []}) {
  final tags = <String>[];
  var text = raw.trim();
  String? store;

  text = text.replaceAllMapped(_parens, (match) {
    final note = match.group(1)!.trim();
    if (note.isNotEmpty) tags.add(note);
    return ' ';
  });

  text = text.replaceAllMapped(_dateClause, (match) {
    tags.add(match.group(0)!.trim());
    return ' ';
  });

  final fromAt = _fromAt.firstMatch(text);
  if (fromAt != null) {
    final phrase = fromAt.group(1)!.trim();
    final matched = _matchingStore(phrase, knownStores);
    if (matched != null) {
      store = matched;
      final remainder = phrase.substring(matched.length).trim();
      text = text.replaceRange(fromAt.start, text.length, remainder.isEmpty ? '' : ' $remainder');
    } else if (phrase.isNotEmpty) {
      tags.add(phrase);
      text = text.replaceRange(fromAt.start, text.length, '');
    }
  }

  text = text.replaceAllMapped(_bareDate, (match) {
    tags.add(match.group(0)!);
    return ' ';
  });

  double? quantity;
  String? unit;
  final stores = _storesLongestFirst(knownStores);
  for (var pass = 0; pass < 4; pass++) {
    final nextQuantity = _takeQuantity(text);
    if (nextQuantity != null) {
      quantity ??= nextQuantity.$1;
      unit ??= nextQuantity.$2;
      text = nextQuantity.$3;
      continue;
    }
    final nextStore = _takeEdgeStore(text, stores);
    if (nextStore != null) {
      store ??= nextStore.$1;
      text = nextStore.$2;
      continue;
    }
    break;
  }

  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return ParsedShoppingInput(
    title: text,
    quantity: quantity,
    unit: unit,
    store: store,
    tags: tags,
    gibberish: isGibberish(text),
  );
}

bool isGibberish(String title) {
  final trimmed = title.trim();
  if (trimmed.isEmpty || trimmed.length > 80) return true;
  if (!RegExp(r'[A-Za-z]').hasMatch(trimmed)) return true;
  final letters = trimmed.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  if (letters.length <= 1) return true;
  if (RegExp(r'(.)\1{4,}').hasMatch(letters)) return true;
  if (_isKeyboardSmash(letters)) return true;
  if (letters.length >= 5 && !RegExp(r'[aeiouy]').hasMatch(letters)) return true;
  final compact = trimmed.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  if (compact.length >= 5 &&
      !RegExp(r'[aeiouy]').hasMatch(compact) &&
      RegExp(r'\d').allMatches(compact).length >= 2) {
    return true;
  }
  return false;
}

bool _isKeyboardSmash(String letters) {
  if (letters.length < 4) return false;
  const rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  for (final row in rows) {
    final reversed = row.split('').reversed.join();
    if (row.contains(letters) || reversed.contains(letters)) return true;
  }
  return false;
}

(double, String?, String)? _takeQuantity(String text) {
  final leading = _leadingQuantity.firstMatch(text);
  if (leading != null && _units.contains(leading.group(2)!.toLowerCase())) {
    return (
      double.parse(leading.group(1)!),
      _normalizeUnit(leading.group(2)!),
      text.substring(leading.end).trim(),
    );
  }
  final trailing = _trailingQuantity.firstMatch(text);
  if (trailing != null && _units.contains(trailing.group(2)!.toLowerCase())) {
    return (
      double.parse(trailing.group(1)!),
      _normalizeUnit(trailing.group(2)!),
      text.substring(0, trailing.start).trim(),
    );
  }
  final count = _leadingCount.firstMatch(text);
  if (count != null) {
    return (double.parse(count.group(1)!), null, text.substring(count.end).trim());
  }
  return null;
}

String _normalizeUnit(String unit) {
  final lower = unit.toLowerCase();
  if (lower == 'lb') return 'lbs';
  if (lower == 'pack' || lower == 'packs') return 'pk';
  return lower;
}

List<String> _storesLongestFirst(List<String> stores) {
  final names = stores
      .map((store) => store.trim())
      .where((store) => store.isNotEmpty && store.toLowerCase() != 'any')
      .toList();
  names.sort((a, b) => b.length.compareTo(a.length));
  return names;
}

String? _matchingStore(String phrase, List<String> stores) {
  final lower = phrase.toLowerCase();
  for (final store in _storesLongestFirst(stores)) {
    final needle = store.toLowerCase();
    if (lower == needle || lower.startsWith('$needle ')) return store;
  }
  return null;
}

(String, String)? _takeEdgeStore(String text, List<String> stores) {
  final lower = text.toLowerCase();
  for (final store in stores) {
    final needle = store.toLowerCase();
    if (lower == needle) return (store, '');
    if (lower.startsWith('$needle ')) {
      return (store, text.substring(store.length).trim());
    }
    if (lower.endsWith(' $needle')) {
      return (store, text.substring(0, text.length - store.length).trim());
    }
  }
  return null;
}
