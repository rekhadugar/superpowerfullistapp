final RegExp _apostrophes = RegExp("['’‘ʼ]");
final RegExp _wordChar = RegExp(r'^[\p{L}\p{N}]$', unicode: true);

/// Lowercase, with straight and curly apostrophes removed, so `Woodman's`,
/// `Woodman’s`, and `Woodmans` compare as the same store.
String foldStoreText(String value) {
  return value.toLowerCase().replaceAll(_apostrophes, '');
}

class StoreHit {
  final String configuredName;
  final int start;
  final int end;

  const StoreHit({
    required this.configuredName,
    required this.start,
    required this.end,
  });
}

/// Every word-bounded store in [text]. Longest names come first, and a tie
/// keeps the earlier one. A store cannot match inside a longer word.
List<StoreHit> findStoreHits(String text, List<String> stores) {
  final folded = _FoldedText(text);
  final hits = <StoreHit>[];
  for (final store in stores) {
    final name = store.trim();
    if (name.isEmpty || foldStoreText(name) == 'any') continue;
    final needle = foldStoreText(name);
    if (needle.isEmpty) continue;
    var from = 0;
    while (from < folded.text.length) {
      final at = folded.text.indexOf(needle, from);
      if (at < 0) break;
      final end = at + needle.length;
      final bounded = (at == 0 || !_isWordChar(folded.text[at - 1])) &&
          (end == folded.text.length || !_isWordChar(folded.text[end]));
      if (!bounded) {
        from = at + 1;
        continue;
      }
      var start = folded.startOf(at);
      var stop = folded.endOf(end);
      while (start > 0 && _apostrophes.hasMatch(text[start - 1])) {
        start--;
      }
      while (stop < text.length && _apostrophes.hasMatch(text[stop])) {
        stop++;
      }
      hits.add(StoreHit(configuredName: name, start: start, end: stop));
      from = end;
    }
  }
  hits.sort((a, b) {
    final byLength = foldStoreText(b.configuredName).length.compareTo(
      foldStoreText(a.configuredName).length,
    );
    if (byLength != 0) return byLength;
    return a.start.compareTo(b.start);
  });
  return hits;
}

class _FoldedText {
  final String text;
  final List<int> origin;

  _FoldedText._(this.text, this.origin);

  factory _FoldedText(String raw) {
    final buffer = StringBuffer();
    final origin = <int>[];
    for (var i = 0; i < raw.length; i++) {
      final char = raw[i];
      if (_apostrophes.hasMatch(char)) continue;
      final lower = char.toLowerCase();
      for (var unit = 0; unit < lower.length; unit++) {
        buffer.write(lower[unit]);
        origin.add(i);
      }
    }
    return _FoldedText._(buffer.toString(), origin);
  }

  int startOf(int foldedIndex) => origin[foldedIndex];

  int endOf(int foldedEnd) {
    final last = origin[foldedEnd - 1];
    var end = last + 1;
    return end;
  }
}

bool _isWordChar(String char) => _wordChar.hasMatch(char);
