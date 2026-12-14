import 'dictionary_key.dart';
import 'item_parser.dart';
import 'quick_add_merge.dart';
import 'store_brands.dart';

/// A shop name found in a shopping line that is not already the item's store.
class StoreOffer {
  final String name;
  final String phrase;
  final String title;

  const StoreOffer({
    required this.name,
    required this.phrase,
    required this.title,
  });
}

/// The item fields after the shopper confirms [confirmedName].
class StoreAssignment {
  final String title;
  final List<String> tags;
  final String store;

  const StoreAssignment({
    required this.title,
    required this.tags,
    required this.store,
  });
}

const Duration storeOfferToastDuration = Duration(seconds: 10);

final RegExp _fromAt = RegExp(r'\b(?:from|at)\s+(.+)$', caseSensitive: false);

const Set<String> _falseWords = {
  'concentrate',
  'scratch',
  'home',
  'frozen',
  'bulk',
  'back',
  'fridge',
  'freezer',
  'pantry',
  'mom',
  'dad',
  'grandma',
  'grandpa',
  'room',
  'temperature',
  'cost',
  'least',
  'once',
  'night',
  'today',
  'tomorrow',
  'work',
  'school',
  'church',
  'california',
  'france',
  'mexico',
  'india',
  'china',
  'italy',
};

const Set<String> _trailWords = {
  'organic',
  'fresh',
  'please',
  'only',
  'raw',
  'ripe',
  'large',
  'small',
  'extra',
  'frozen',
  'cold',
  'hot',
  'new',
  'best',
  'local',
  'imported',
  'thanks',
  'thank',
};

const Set<String> _shopSuffixes = {
  'market',
  'mart',
  'groceries',
  'grocery',
  'store',
  'shop',
  'foods',
  'bazaar',
  'supermarket',
  'brothers',
};

/// A place-like `from` or `at` phrase, when the parser did not already
/// choose a store. Food words, short common phrases, and a one-word name
/// without a shop word stay out.
StoreOffer? proposeStoreOffer({
  required String rawTitle,
  required List<String> knownStores,
  required Set<String> dictionaryKeys,
}) {
  final parsed = parseShoppingInput(
    rawTitle,
    knownStores: shoppingKnownStores(
      text: rawTitle,
      configured: knownStores,
      dictionaryKeys: dictionaryKeys,
    ),
    dictionaryKeys: dictionaryKeys,
  );
  if (parsed.store != null) return null;
  final match = _fromAt.firstMatch(rawTitle.trim());
  if (match == null) return null;
  final phrase = match.group(1)!.trim();
  final name = _placeName(phrase, dictionaryKeys);
  if (name == null || name.isEmpty) return null;
  final title = parsed.title.trim();
  return StoreOffer(
    name: name,
    phrase: phrase,
    title: title.isEmpty ? rawTitle.trim() : title,
  );
}

/// The saved spelling when [typed] matches a store the list already has.
/// An empty result means the name cannot be saved.
String confirmedStoreName(String typed, List<String> existing) {
  final clean = typed.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.isEmpty || StoreBrands.normalize(clean) == 'any') return '';
  for (final name in existing) {
    if (StoreBrands.normalize(name) == StoreBrands.normalize(clean)) return name;
  }
  return clean;
}

StoreAssignment applyStoreOffer({
  required String title,
  required List<String> tags,
  required StoreOffer offer,
  required String confirmedName,
}) {
  final store = confirmedName.trim();
  final nextTitle = _same(title, '${offer.title} ${offer.phrase}') || _contains(title, offer.phrase)
      ? offer.title
      : title;
  final nextTags = [
    for (final tag in tags)
      if (!_same(tag, offer.phrase) && !_same(tag, offer.name) && !_same(tag, store)) tag,
  ];
  final kept = nextTitle.trim();
  return StoreAssignment(
    title: kept.isEmpty ? title : kept,
    tags: nextTags,
    store: store,
  );
}

String? _placeName(String phrase, Set<String> dictionaryKeys) {
  final words = phrase.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
  if (words.isEmpty || _isFalse(words.first)) return null;
  while (words.length > 1 && _isTrail(words.last, dictionaryKeys)) {
    words.removeLast();
  }
  if (_token(words.first) == 'the') words.removeAt(0);
  while (words.length > 1 && _isTrail(words.last, dictionaryKeys)) {
    words.removeLast();
  }
  if (words.isEmpty || words.any(_isFalse)) return null;
  if (words.every((word) => _inDictionary(word, dictionaryKeys))) return null;
  final cleaned = words.join(' ');
  final branded = _catalogName(cleaned);
  if (branded != null) return branded;
  if (words.length == 1 && !_shopSuffixes.contains(_token(words.single))) return null;
  return formatSuggestionTitle(cleaned);
}

String? _catalogName(String cleaned) {
  final brand = StoreBrands.match(cleaned);
  if (brand == null) return null;
  final brandKey = StoreBrands.normalize(brand.name);
  final key = StoreBrands.normalize(cleaned);
  if (key == brandKey || (key.startsWith(brandKey) && key.length - brandKey.length <= 3)) {
    return brand.name;
  }
  return null;
}

bool _isTrail(String word, Set<String> dictionaryKeys) {
  final token = _token(word);
  if (_shopSuffixes.contains(token)) return false;
  if (_trailWords.contains(token)) return true;
  return _inDictionary(word, dictionaryKeys);
}

bool _isFalse(String word) => _falseWords.contains(_token(word));

bool _inDictionary(String word, Set<String> dictionaryKeys) {
  final key = dictionaryKey(word);
  return key.isNotEmpty && dictionaryKeys.contains(key);
}

String _token(String word) => word.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

bool _contains(String title, String phrase) => title.toLowerCase().contains(phrase.toLowerCase());

bool _same(String left, String right) =>
    left.trim().toLowerCase() == right.trim().toLowerCase();
