import 'dictionary_key.dart';
import 'quantity_format.dart';
import 'store_brands.dart';
import 'store_match.dart';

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
  'pound',
  'pounds',
  'oz',
  'ounce',
  'ounces',
  'gal',
  'gallon',
  'gallons',
  'g',
  'gram',
  'grams',
  'kg',
  'kilogram',
  'kilograms',
  'kilo',
  'kilos',
  'mg',
  'milligram',
  'milligrams',
  'ml',
  'milliliter',
  'milliliters',
  'millilitre',
  'millilitres',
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
  'piece',
  'pieces',
  'ct',
  'count',
  'dozen',
  'doz',
  'cup',
  'cups',
  'tbsp',
  'tablespoon',
  'tablespoons',
  'tsp',
  'teaspoon',
  'teaspoons',
  'pt',
  'pts',
  'qt',
  'qts',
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
  r'^(\d+(?:\.\d+)?)(?:\s*-\s*|\s*)([A-Za-z]+)\b[\s-]*',
);
final RegExp _leadingCount = RegExp(r'^(\d+(?:\.\d+)?)\s+(?=\S)');
final RegExp _trailingQuantity = RegExp(
  r'(?:^|\s)(\d+(?:\.\d+)?)(?:\s*-\s*|\s*)([A-Za-z]+)\s*$',
);
final RegExp _parens = RegExp(r'\(([^)]*)\)');
final RegExp _dateClause = RegExp(
  r'\b(?:exp(?:iry|ires)?|best by|use by|before|needed|for|on|by)\s+(\d{1,2}[/-]\d{1,2}(?:[/-]\d{2,4})?|(?:mon|tue|wed|thu|fri|sat|sun)[a-z]*|today|tomorrow)\b',
  caseSensitive: false,
);
final RegExp _bareDate = RegExp(r'\b\d{1,2}[/-]\d{1,2}[/-]\d{2,4}\b|\b\d{1,2}-\d{1,2}\b');
final RegExp _fromAt = RegExp(r'\b(?:from|at)\s+(.+)$', caseSensitive: false);

/// Pulls quantity, unit, store, and tags out of a shopping name.
///
/// Product numbers stay in the title: `2% Milk`, `PlayStation 5`, `7-Up`, `WD-40`.
/// A spelled unit such as `grams` is taken with the quantity, including `100g`
/// and a unit in the middle of the name. A pack or other count is the quantity
/// when one is present. Every other measurement is a tag. The word `of` after
/// a unit is not part of the title.
ParsedShoppingInput parseShoppingInput(
  String raw, {
  List<String> knownStores = const [],
  Set<String> dictionaryKeys = const {},
}) {
  final tags = <String>[];
  var text = raw.trim();
  String? store;

  text = text.replaceAllMapped(_parens, (match) {
    final note = match.group(1)!.trim();
    if (note.isEmpty) return ' ';
    final inner = chooseGuardedStore(
      note,
      knownStores: knownStores,
      dictionaryKeys: dictionaryKeys,
      allowEmptyRemainder: true,
    );
    if (inner != null && store == null) {
      store = inner.configuredName;
      final remainder = storeTagRemainder(note, inner);
      if (remainder.isNotEmpty) tags.add(remainder);
      return ' ';
    }
    tags.add(note);
    return ' ';
  });

  text = text.replaceAllMapped(_dateClause, (match) {
    tags.add(match.group(0)!.trim());
    return ' ';
  });

  final orStores = _orStorePhrase(text, knownStores);
  if (orStores != null) {
    tags.add(orStores.$1);
    text = orStores.$2;
  } else {
    final storeHit = chooseGuardedStore(
      text,
      knownStores: knownStores,
      dictionaryKeys: dictionaryKeys,
    );
    if (storeHit != null && store == null) {
      store = storeHit.configuredName;
      final span = _expandStoreSpan(text, storeHit.start, storeHit.end);
      text = '${text.substring(0, span.$1)} ${text.substring(span.$2)}';
    } else if (store == null) {
      final fromAt = _fromAt.firstMatch(text);
      if (fromAt != null) {
        final phrase = fromAt.group(1)!.trim();
        final head = phrase.split(RegExp(r'\s+')).first.toLowerCase();
        if (phrase.isNotEmpty && head != 'concentrate') {
          tags.add(phrase);
          text = text.replaceRange(fromAt.start, text.length, '');
        }
      }
    }
  }

  text = text.replaceAllMapped(_bareDate, (match) {
    tags.add(match.group(0)!);
    return ' ';
  });

  double? quantity;
  String? unit;
  final dual = _takeDualQuantity(text);
  if (dual != null) {
    quantity = dual.$1;
    unit = '';
    text = dual.$3;
  } else {
    final spans = _measurementSpans(text);
    if (spans.isNotEmpty) {
      final primary = _primaryMeasurement(text, spans);
      quantity = primary.quantity;
      unit = primary.unit;
      for (final span in spans) {
        if (identical(span, primary)) continue;
        _addMeasurementTag(tags, span.quantity, span.unit);
      }
      text = _removeMeasurements(text, spans);
    }
    for (var pass = 0; pass < 4; pass++) {
      final nextQuantity = _takeQuantity(text);
      if (nextQuantity == null) break;
      if (quantity == null) {
        quantity = nextQuantity.$1;
        unit = nextQuantity.$2;
      } else {
        _addMeasurementTag(tags, nextQuantity.$1, nextQuantity.$2);
      }
      text = nextQuantity.$3;
    }
  }

  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  final chosenStore = store;
  if (chosenStore != null) {
    final parts = _splitCompound(text);
    if (parts.isEmpty) {
      text = chosenStore;
    } else {
      text = parts.first;
      tags.addAll(parts.skip(1));
    }
  }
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
      _titleAfterUnit(text.substring(leading.end)),
    );
  }
  final trailing = _trailingQuantity.firstMatch(text);
  if (trailing != null && _units.contains(trailing.group(2)!.toLowerCase())) {
    return (
      double.parse(trailing.group(1)!),
      _normalizeUnit(trailing.group(2)!),
      _titleAfterUnit(text.substring(0, trailing.start)),
    );
  }
  final count = _leadingCount.firstMatch(text);
  if (count != null) {
    final rest = text.substring(count.end);
    final token = RegExp(r'^[A-Za-z]+').firstMatch(rest)?.group(0)?.toLowerCase();
    if (token != null && _lengthWords.contains(token)) return null;
    if (token == 'island' && RegExp(r'^1000\b').hasMatch(text.trim())) return null;
    return (double.parse(count.group(1)!), null, rest.trim());
  }
  return null;
}

const Set<String> _lengthWords = {
  'ft',
  'foot',
  'feet',
  'in',
  'inch',
  'inches',
  'mm',
  'cm',
  'meter',
  'meters',
  'metre',
  'metres',
};

(double, String, String)? _takeDualQuantity(String text) {
  final multiplier = RegExp(r'^(.*?)\s+x\s*(\d+)\s*$', caseSensitive: false).firstMatch(text);
  if (multiplier != null) {
    final title = multiplier.group(1)!.trim();
    if (title.isNotEmpty) {
      return (double.parse(multiplier.group(2)!), '', title);
    }
  }
  final pack = RegExp(r'^(\d+(?:\.\d+)?)\s+(\d+)-([A-Za-z]+)\b\s*(.*)$').firstMatch(text);
  if (pack != null && pack.group(3)!.toLowerCase() == 'pack') {
    final size = pack.group(2)!;
    final rest = pack.group(4)!.trim();
    final title = rest.isEmpty ? '$size-pack' : '$size-pack $rest';
    return (double.parse(pack.group(1)!), '', title);
  }
  return null;
}

(String, String)? _orStorePhrase(String text, List<String> stores) {
  final hits = findStoreHits(text, stores).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  for (var i = 0; i < hits.length; i++) {
    for (var j = i + 1; j < hits.length; j++) {
      if (hits[j].start < hits[i].end) continue;
      final between = text.substring(hits[i].end, hits[j].start).trim().toLowerCase();
      if (between != 'or') continue;
      final tag = text.substring(hits[i].start, hits[j].end).replaceAll(RegExp(r'\s+'), ' ').trim();
      final remainder = '${text.substring(0, hits[i].start)} ${text.substring(hits[j].end)}'
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (tag.isEmpty || remainder.isEmpty) continue;
      return (tag, remainder);
    }
  }
  return null;
}

const Set<String> _countUnits = {
  'pk',
  'pc',
  'pcs',
  'box',
  'boxes',
  'bag',
  'bags',
  'can',
  'cans',
  'bottle',
  'bottles',
  'carton',
  'cartons',
  'jar',
  'jars',
  'bunch',
  'bunches',
  'dozen',
  'ct',
  'count',
  'roll',
  'rolls',
  'pair',
  'pairs',
};

class _Measure {
  final int start;
  final int end;
  final double quantity;
  final String unit;

  const _Measure({
    required this.start,
    required this.end,
    required this.quantity,
    required this.unit,
  });
}

List<_Measure> _measurementSpans(String text) {
  final spans = <_Measure>[];
  var index = 0;
  while (index < text.length) {
    if (!_startsNumber(text, index)) {
      index++;
      continue;
    }
    final read = _readMeasure(text, index);
    if (read == null) {
      index++;
      continue;
    }
    final measure = read.measure;
    if (measure != null) spans.add(measure);
    index = read.end > index ? read.end : index + 1;
  }
  return spans;
}

({int end, _Measure? measure})? _readMeasure(String text, int index) {
  final rest = text.substring(index);
  final mixed = RegExp(r'^(\d+)\s+(\d+)\s*/\s*(\d+)\s+([A-Za-z]+)\b[\s-]*').firstMatch(rest);
  if (mixed != null && _units.contains(mixed.group(4)!.toLowerCase())) {
    final denominator = double.parse(mixed.group(3)!);
    if (denominator != 0) {
      final whole = double.parse(mixed.group(1)!);
      final numerator = double.parse(mixed.group(2)!);
      return (
        end: index + mixed.end,
        measure: _Measure(
          start: index,
          end: index + mixed.end,
          quantity: whole + numerator / denominator,
          unit: _normalizeUnit(mixed.group(4)!),
        ),
      );
    }
  }
  final fraction = RegExp(r'^(\d+)\s*/\s*(\d+)\s+([A-Za-z]+)\b[\s-]*').firstMatch(rest);
  if (fraction != null && _units.contains(fraction.group(3)!.toLowerCase())) {
    final denominator = double.parse(fraction.group(2)!);
    if (denominator != 0) {
      return (
        end: index + fraction.end,
        measure: _Measure(
          start: index,
          end: index + fraction.end,
          quantity: double.parse(fraction.group(1)!) / denominator,
          unit: _normalizeUnit(fraction.group(3)!),
        ),
      );
    }
  }
  final plain = RegExp(r'^(\d+(?:\.\d+)?)(?:\s*-\s*|\s*)([A-Za-z]+)\b[\s-]*').firstMatch(rest);
  if (plain == null) return null;
  final word = plain.group(2)!.toLowerCase();
  if (!_units.contains(word) || _lengthWords.contains(word)) {
    return (end: index + plain.end, measure: null);
  }
  return (
    end: index + plain.end,
    measure: _Measure(
      start: index,
      end: index + plain.end,
      quantity: double.parse(plain.group(1)!),
      unit: _normalizeUnit(word),
    ),
  );
}

bool _startsNumber(String text, int index) {
  final unit = text.codeUnitAt(index);
  if (unit < 0x30 || unit > 0x39) return false;
  if (index == 0) return true;
  final previous = text.codeUnitAt(index - 1);
  final digit = previous >= 0x30 && previous <= 0x39;
  final letter = (previous >= 0x41 && previous <= 0x5a) || (previous >= 0x61 && previous <= 0x7a);
  return !digit && !letter;
}

_Measure _primaryMeasurement(String text, List<_Measure> spans) {
  final counts = spans.where((span) => _countUnits.contains(span.unit)).toList();
  if (counts.isNotEmpty) return counts.last;
  final start = text.length - text.trimLeft().length;
  for (final span in spans) {
    if (span.start <= start) return span;
  }
  final finish = text.trimRight().length;
  for (final span in spans.reversed) {
    if (span.end >= finish) return span;
  }
  return spans.first;
}

String _removeMeasurements(String text, List<_Measure> spans) {
  final sorted = [...spans]..sort((a, b) => a.start.compareTo(b.start));
  final buffer = StringBuffer();
  var cursor = 0;
  for (final span in sorted) {
    if (span.start < cursor) continue;
    buffer.write(text.substring(cursor, span.start));
    cursor = span.end;
    final of = RegExp(r'^\s*of\b', caseSensitive: false).firstMatch(text.substring(cursor));
    if (of != null) cursor += of.end;
  }
  buffer.write(text.substring(cursor));
  return buffer.toString();
}

void _addMeasurementTag(List<String> tags, double amount, String? unit) {
  if (unit == null || unit.isEmpty) return;
  final label = '${formatQuantity(amount)} $unit';
  if (tags.any((tag) => tag.toLowerCase() == label.toLowerCase())) return;
  tags.add(label);
}

String _titleAfterUnit(String text) {
  final trimmed = text.trim();
  final stripped = trimmed.replaceFirst(RegExp(r'^of\b\s*', caseSensitive: false), '').trim();
  return stripped.isEmpty ? trimmed : stripped;
}

String _normalizeUnit(String unit) {
  switch (unit.toLowerCase()) {
    case 'lb':
    case 'pound':
    case 'pounds':
      return 'lbs';
    case 'pack':
    case 'packs':
      return 'pk';
    case 'gram':
    case 'grams':
      return 'grams';
    case 'kilogram':
    case 'kilograms':
    case 'kilo':
    case 'kilos':
      return 'kg';
    case 'milligram':
    case 'milligrams':
      return 'mg';
    case 'milliliter':
    case 'milliliters':
    case 'millilitre':
    case 'millilitres':
      return 'ml';
    case 'piece':
    case 'pieces':
      return 'pcs';
    case 'tablespoon':
    case 'tablespoons':
    case 'tbsp':
      return 'tbsp';
    case 'teaspoon':
    case 'teaspoons':
    case 'tsp':
      return 'tsp';
    case 'cup':
    case 'cups':
      return 'cup';
    case 'pt':
    case 'pts':
      return 'pint';
    case 'qt':
    case 'qts':
      return 'quart';
    case 'doz':
      return 'dozen';
    default:
      return unit.toLowerCase();
  }
}

(int, int) _expandStoreSpan(String text, int start, int end) {
  var left = _skipSpaceBack(text, start);
  final prep = _readWordBack(text, left, const {'from', 'at'});
  if (prep != null) left = prep;
  left = _skipSpaceBack(text, left);
  final onlyLeft = _readWordBack(text, left, const {'only'});
  if (onlyLeft != null) left = onlyLeft;

  var right = _skipSpace(text, end);
  final onlyRight = _readWord(text, right, const {'only'});
  if (onlyRight != null) right = onlyRight;
  return (left, right);
}

int _skipSpace(String text, int index) {
  var i = index;
  while (i < text.length && text[i].trim().isEmpty) {
    i++;
  }
  return i;
}

int _skipSpaceBack(String text, int index) {
  var i = index;
  while (i > 0 && text[i - 1].trim().isEmpty) {
    i--;
  }
  return i;
}

int? _readWord(String text, int index, Set<String> words) {
  if (index >= text.length) return null;
  final match = RegExp(r'^[A-Za-z]+').matchAsPrefix(text.substring(index));
  if (match == null) return null;
  if (!words.contains(match.group(0)!.toLowerCase())) return null;
  return index + match.end;
}

int? _readWordBack(String text, int index, Set<String> words) {
  var start = index;
  while (start > 0 && RegExp(r'[A-Za-z]').hasMatch(text[start - 1])) {
    start--;
  }
  if (start == index) return null;
  final word = text.substring(start, index).toLowerCase();
  if (!words.contains(word)) return null;
  return start;
}

List<String> _splitCompound(String text) {
  final parts = text.split(RegExp(r'\s*,\s*|\s+\band\b\s+', caseSensitive: false));
  return parts.map(_trimEdgeConnectors).where((part) => part.isNotEmpty).toList();
}

String _trimEdgeConnectors(String value) {
  var text = value.trim();
  final lead = RegExp(r'^(?:and\b|&|,|-)\s*', caseSensitive: false);
  final tail = RegExp(r'\s*(?:and\b|&|,|-)$', caseSensitive: false);
  var changed = true;
  while (changed && text.isNotEmpty) {
    final next = text.replaceFirst(lead, '').replaceFirst(tail, '').trim();
    changed = next != text;
    text = next;
  }
  return text;
}

const Set<String> _cueWords = {'from', 'at', 'only'};
const Set<String> _storeDescriptors = {'sized', 'size', 'choice'};
const Set<String> _ambiguousStoreWords = {'giant'};
const Set<String> _stopWords = {
  'a',
  'an',
  'the',
  'and',
  'or',
  'of',
  'with',
  'from',
  'at',
  'only',
  'to',
  'for',
};

class _TextWord {
  final String text;
  final int start;
  final int end;

  const _TextWord(this.text, this.start, this.end);
}

/// Stores a shopping name may name.
///
/// The list's saved stores are always included. Chains from the grocery
/// catalog are included too. Until the dictionary is loaded, a catalog chain
/// is included only when the name cues it with `from`, `at`, or `only`.
List<String> shoppingKnownStores({
  required String text,
  required List<String> configured,
  required Set<String> dictionaryKeys,
}) {
  if (dictionaryKeys.isNotEmpty) return StoreBrands.merge(configured);
  final seen = configured.map(StoreBrands.normalize).toSet();
  final next = List<String>.from(configured);
  for (final hit in findStoreHits(text, StoreBrands.names)) {
    if (!_hasStoreCue(text, hit)) continue;
    if (seen.add(StoreBrands.normalize(hit.configuredName))) next.add(hit.configuredName);
  }
  return next;
}

/// Longest safe store in [text]. A dictionary phrase such as `apple juice`
/// stays intact. A store whose own key is in the dictionary needs `from`,
/// `at`, or `only`. [allowEmptyRemainder] is for a cloud tag that is itself
/// the store name.
StoreHit? chooseGuardedStore(
  String text, {
  required List<String> knownStores,
  required Set<String> dictionaryKeys,
  bool allowEmptyRemainder = false,
}) {
  final rejected = <StoreHit>[];
  for (final hit in findStoreHits(text, knownStores)) {
    if (rejected.any((prior) => hit.start < prior.end && prior.start < hit.end)) {
      continue;
    }
    final blocked = _dictionaryProtects(text, hit, dictionaryKeys) ||
        _followedByDescriptor(text, hit) ||
        (!_hasStoreCue(text, hit) && _storeIsAmbiguous(hit.configuredName, dictionaryKeys)) ||
        (!allowEmptyRemainder && !_titleRemains(text, hit));
    if (blocked) {
      rejected.add(hit);
      continue;
    }
    return hit;
  }
  return null;
}

/// Words left in a tag after the store phrase, cue, and connectors are gone.
String storeTagRemainder(String text, StoreHit hit) {
  final parts = _splitCompound(_textWithoutStore(text, hit));
  final kept = parts.where((part) {
    return part.split(RegExp(r'\s+')).any((word) => !_isStopWord(word));
  });
  return kept.join(', ');
}

String _textWithoutStore(String text, StoreHit hit) {
  final span = _expandStoreSpan(text, hit.start, hit.end);
  return '${text.substring(0, span.$1)} ${text.substring(span.$2)}'
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String normalizedStoreKey(String value) => dictionaryKey(foldStoreText(value));

bool _storeIsAmbiguous(String name, Set<String> dictionaryKeys) {
  final key = normalizedStoreKey(name);
  if (key.isEmpty) return false;
  if (dictionaryKeys.contains(key) || _ambiguousStoreWords.contains(key)) return true;
  return key.split(' ').any(_ambiguousStoreWords.contains);
}

bool _followedByDescriptor(String text, StoreHit hit) {
  final words = _textWords(text);
  final covered = <int>[];
  for (var i = 0; i < words.length; i++) {
    if (words[i].start < hit.end && words[i].end > hit.start) covered.add(i);
  }
  if (covered.isEmpty) return false;
  final next = covered.last + 1;
  if (next >= words.length) return false;
  return _storeDescriptors.contains(_wordToken(words[next].text));
}

bool _dictionaryProtects(String text, StoreHit hit, Set<String> dictionaryKeys) {
  if (dictionaryKeys.isEmpty) return false;
  final words = _textWords(text);
  if (words.isEmpty) return false;
  final fullKey = normalizedStoreKey(words.map((word) => word.text).join(' '));
  if (fullKey.isNotEmpty && dictionaryKeys.contains(fullKey)) return true;

  final covered = <int>[];
  for (var i = 0; i < words.length; i++) {
    if (words[i].start < hit.end && words[i].end > hit.start) covered.add(i);
  }
  if (covered.isEmpty) return false;
  final first = covered.first;
  final last = covered.last;
  for (var size = 2; size <= 3; size++) {
    for (var start = 0; start + size <= words.length; start++) {
      final end = start + size - 1;
      if (end < first || start > last) continue;
      var productWord = false;
      for (var i = start; i <= end; i++) {
        if (i >= first && i <= last) continue;
        final token = _wordToken(words[i].text);
        if (_cueWords.contains(token) || _stopWords.contains(token)) continue;
        productWord = true;
      }
      if (!productWord) continue;
      final phrase = words.sublist(start, end + 1).map((word) => word.text).join(' ');
      final key = normalizedStoreKey(phrase);
      if (key.isNotEmpty && dictionaryKeys.contains(key)) return true;
    }
  }
  return false;
}

bool _hasStoreCue(String text, StoreHit hit) {
  final words = _textWords(text);
  final covered = <int>[];
  for (var i = 0; i < words.length; i++) {
    if (words[i].start < hit.end && words[i].end > hit.start) covered.add(i);
  }
  if (covered.isEmpty) return false;
  final first = covered.first;
  final last = covered.last;
  if (first > 0 && _wordToken(words[first - 1].text) == 'from') return true;
  if (first > 0 && _wordToken(words[first - 1].text) == 'at') return true;
  if (last + 1 < words.length && _wordToken(words[last + 1].text) == 'only') return true;
  return false;
}

bool _titleRemains(String text, StoreHit hit) {
  final parts = _splitCompound(_textWithoutStore(text, hit));
  if (parts.isEmpty) return false;
  return parts.first.split(RegExp(r'\s+')).any((word) => !_isStopWord(word));
}

bool _isStopWord(String word) {
  final token = _wordToken(word);
  return token.isEmpty || _stopWords.contains(token);
}

String _wordToken(String word) {
  return foldStoreText(word).replaceAll(RegExp(r'[^a-z0-9]'), '');
}

List<_TextWord> _textWords(String text) {
  final words = <_TextWord>[];
  for (final match in RegExp(r'\S+').allMatches(text)) {
    words.add(_TextWord(match.group(0)!, match.start, match.end));
  }
  return words;
}
