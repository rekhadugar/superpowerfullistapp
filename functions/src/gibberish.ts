/** Keep this identical to `isGibberish` in `lib/engine/item_parser.dart`. */
export function isGibberish(title: string): boolean {
  const trimmed = title.trim();
  if (trimmed.length === 0 || trimmed.length > 80) return true;
  if (!/[A-Za-z]/.test(trimmed)) return true;
  const letters = trimmed.toLowerCase().replace(/[^a-z]/g, '');
  if (letters.length <= 1) return true;
  if (/(.)\1{4,}/.test(letters)) return true;
  if (isKeyboardSmash(letters)) return true;
  if (letters.length >= 5 && !/[aeiouy]/.test(letters)) return true;
  const compact = trimmed.toLowerCase().replace(/[^a-z0-9]/g, '');
  if (compact.length >= 5 && !/[aeiouy]/.test(compact) && (compact.match(/\d/g) || []).length >= 2) {
    return true;
  }
  return false;
}

function isKeyboardSmash(letters: string): boolean {
  if (letters.length < 4) return false;
  const rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  for (const row of rows) {
    const reversed = row.split('').reverse().join('');
    if (row.includes(letters) || reversed.includes(letters)) return true;
  }
  return false;
}
