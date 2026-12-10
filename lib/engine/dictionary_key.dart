/// Shared lookup key for the dictionary, Tier 1 overrides, and later the
/// cloud cache. Scripts and the app both call this.
///
/// Letters and digits stay. `2%` stays. `&` becomes `and`. Each word is
/// singularized lightly. `hummus`, `oats`, `jeans`, and `grits` are left
/// alone. `peaches`, `dishes`, and `boxes` drop `es`.
String dictionaryKey(String name) {
  final buffer = StringBuffer();
  var pendingSpace = false;
  var hasLetter = false;

  void space() {
    if (buffer.isNotEmpty) pendingSpace = true;
  }

  for (final rune in name.toLowerCase().runes) {
    final isDigit = rune >= 0x30 && rune <= 0x39;
    final isLetter = rune >= 0x61 && rune <= 0x7a;
    if (isDigit || isLetter || rune == 0x25) {
      if (pendingSpace) buffer.write(' ');
      pendingSpace = false;
      buffer.writeCharCode(rune);
      if (isLetter) hasLetter = true;
      continue;
    }
    if (rune == 0x26) {
      space();
      if (pendingSpace) buffer.write(' ');
      pendingSpace = false;
      buffer.write('and');
      space();
      continue;
    }
    space();
  }

  final raw = buffer.toString().trim();
  if (!hasLetter || raw.length > 80) return '';
  final singular = raw.split(' ').map(singularizeToken).join(' ');
  return singular.length > 80 ? '' : singular;
}

const Set<String> _keepPlural = {
  'hummus',
  'oats',
  'jeans',
  'glasses',
  'series',
  'species',
  'clothes',
  'news',
  'shorts',
  'pants',
  'leggings',
  'scissors',
  'molasses',
  'asparagus',
  'couscous',
  'citrus',
  'grits',
};

/// Plurals that add only `s` even though they end in `che`, `she`, or `xe`.
const Set<String> _pluralAddsS = {
  'axe',
  'brioche',
  'brochure',
  'cache',
  'cliche',
  'creche',
  'douche',
  'gauche',
  'moustache',
  'mustache',
  'niche',
  'pickaxe',
  'quiche',
};

String singularizeToken(String word) {
  if (_keepPlural.contains(word) || word.length <= 3) return word;
  if (word.endsWith('ies') &&
      word.length > 4 &&
      !word.endsWith('kies') &&
      !word.endsWith('nies') &&
      !word.endsWith('vies')) {
    return '${word.substring(0, word.length - 3)}y';
  }
  if (word.endsWith('oes') && word.length > 5) {
    return word.substring(0, word.length - 2);
  }
  if ((word.endsWith('ches') || word.endsWith('shes') || word.endsWith('xes')) &&
      word.length > 4) {
    final dropS = word.substring(0, word.length - 1);
    if (_pluralAddsS.contains(dropS)) return dropS;
    return word.substring(0, word.length - 2);
  }
  if (word.endsWith('s') &&
      !word.endsWith('ss') &&
      !word.endsWith('us') &&
      !word.endsWith('is')) {
    return word.substring(0, word.length - 1);
  }
  return word;
}
