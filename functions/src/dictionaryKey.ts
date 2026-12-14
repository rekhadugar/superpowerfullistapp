/** Keep this identical to `lib/engine/dictionary_key.dart`. */
const keepPlural = new Set([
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
]);

const pluralAddsS = new Set([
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
]);

export function singularizeToken(word: string): string {
  if (keepPlural.has(word) || word.length <= 3) return word;
  if (
    word.endsWith('ies') &&
    word.length > 4 &&
    !word.endsWith('kies') &&
    !word.endsWith('nies') &&
    !word.endsWith('vies')
  ) {
    return `${word.slice(0, -3)}y`;
  }
  if (word.endsWith('oes') && word.length > 5) {
    return word.slice(0, -2);
  }
  if (
    (word.endsWith('ches') || word.endsWith('shes') || word.endsWith('xes')) &&
    word.length > 4
  ) {
    const dropS = word.slice(0, -1);
    if (pluralAddsS.has(dropS)) return dropS;
    return word.slice(0, -2);
  }
  if (word.endsWith('s') && !word.endsWith('ss') && !word.endsWith('us') && !word.endsWith('is')) {
    return word.slice(0, -1);
  }
  return word;
}

export function dictionaryKey(name: string): string {
  let raw = '';
  let pendingSpace = false;
  let hasLetter = false;

  const space = () => {
    if (raw.length > 0) pendingSpace = true;
  };

  const lower = name.toLowerCase();
  for (let i = 0; i < lower.length; i++) {
    const char = lower[i];
    const code = lower.charCodeAt(i);
    const isDigit = code >= 0x30 && code <= 0x39;
    const isLetter = code >= 0x61 && code <= 0x7a;
    if (isDigit || isLetter || char === '%') {
      if (pendingSpace) raw += ' ';
      pendingSpace = false;
      raw += char;
      if (isLetter) hasLetter = true;
      continue;
    }
    if (char === '&') {
      space();
      if (pendingSpace) raw += ' ';
      pendingSpace = false;
      raw += 'and';
      space();
      continue;
    }
    space();
  }

  raw = raw.trim();
  if (!hasLetter || raw.length > 80) return '';
  const singular = raw.split(' ').map(singularizeToken).join(' ');
  return singular.length > 80 ? '' : singular;
}
