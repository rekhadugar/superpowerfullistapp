/// Ranks suggestion titles for quick add and the edit sheet.
///
/// An exact title comes first, then a title that starts with the query, then
/// a later word that starts with it, then a shorter title. Remaining room can
/// be filled by a spelling correction: one edit for a query of 3 to 5 letters,
/// two edits from 6 letters up. The compared word has to start with the same
/// letter and be at least 3 letters long. An adjacent swap counts as one edit.
class SuggestionRanker {
  static const int minLengthForCorrection = 3;
  static const int singleEditUntilLength = 6;
  static const int correctionLimit = 8;
  static const int _exact = 0;
  static const int _titlePrefix = 1;
  static const int _wordPrefix = 2;
  static const int _correction = 3;
  static const int correctionKind = _correction;

  static int correctionBudget(String query) {
    if (query.length < minLengthForCorrection) return 0;
    if (query.length < singleEditUntilLength) return 1;
    return 2;
  }

  static List<T> rank<T>({
    required String query,
    required List<T> candidates,
    required String Function(T item) titleOf,
    int? limit,
  }) {
    final scored = score<T>(query: query, candidates: candidates, titleOf: titleOf);
    if (query.trim().isEmpty) {
      if (limit == null) return List<T>.from(candidates);
      return candidates.take(limit).toList();
    }
    scored.sort(_byRank);
    return _take(scored, limit).map((hit) => hit.item).toList();
  }

  /// Every prefix or spelling hit. Callers that need a grocery or personal
  /// band sort this list themselves.
  static List<ScoredSuggestion<T>> score<T>({
    required String query,
    required List<T> candidates,
    required String Function(T item) titleOf,
  }) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return <ScoredSuggestion<T>>[];
    final hits = <ScoredSuggestion<T>>[];
    final budget = correctionBudget(normalized);

    for (var index = 0; index < candidates.length; index++) {
      final item = candidates[index];
      final title = titleOf(item).trim().toLowerCase();
      if (title.isEmpty) continue;
      final kind = _prefixKind(title, normalized);
      if (kind != null) {
        hits.add(ScoredSuggestion(item, kind, 0, title, index));
        continue;
      }
      if (budget == 0) continue;
      final distance = _correctionDistance(title, normalized, budget);
      if (distance == null || distance == 0) continue;
      hits.add(ScoredSuggestion(item, _correction, distance, title, index));
    }
    return hits;
  }

  static int _byRank<T>(ScoredSuggestion<T> a, ScoredSuggestion<T> b) {
    final byKind = a.kind.compareTo(b.kind);
    if (byKind != 0) return byKind;
    if (a.kind == _correction) {
      final byDistance = a.distance.compareTo(b.distance);
      if (byDistance != 0) return byDistance;
    }
    final byLength = a.title.length.compareTo(b.title.length);
    if (byLength != 0) return byLength;
    final byTitle = a.title.compareTo(b.title);
    if (byTitle != 0) return byTitle;
    return a.index.compareTo(b.index);
  }

  static List<ScoredSuggestion<T>> _take<T>(List<ScoredSuggestion<T>> scored, int? limit) {
    if (limit == null) {
      final prefixes = scored.where((hit) => hit.kind != _correction).length;
      final room = prefixes + correctionLimit;
      return scored.length <= room ? scored : scored.take(room).toList();
    }
    return scored.take(limit).toList();
  }

  static int? _prefixKind(String title, String query) {
    if (title == query) return _exact;
    if (title.startsWith(query)) return _titlePrefix;
    for (final word in title.split(RegExp(r'\s+'))) {
      if (word.startsWith(query)) return _wordPrefix;
    }
    return null;
  }

  static int? _correctionDistance(String title, String query, int budget) {
    int? best;
    void consider(String candidate) {
      if (candidate.length < minLengthForCorrection || candidate[0] != query[0]) return;
      final distance = boundedDamerau(candidate, query, budget);
      if (distance == null) return;
      if (best == null || distance < best!) best = distance;
    }

    consider(title);
    if (title.contains(' ')) {
      for (final word in title.split(RegExp(r'\s+'))) {
        consider(word);
      }
    }
    if (best == null || best == 0) return null;
    return best;
  }

  /// Optimal string alignment distance. Returns null when the distance is
  /// above [maxDistance]. One adjacent transposition costs 1.
  static int? boundedDamerau(String source, String target, int maxDistance) {
    if ((source.length - target.length).abs() > maxDistance) return null;
    if (source == target) return 0;

    final width = target.length + 1;
    var older = List<int>.filled(width, 0);
    var previous = List<int>.generate(width, (index) => index);
    var current = List<int>.filled(width, 0);

    for (var i = 1; i <= source.length; i++) {
      current[0] = i;
      var rowMin = current[0];
      for (var j = 1; j <= target.length; j++) {
        final substitution = source[i - 1] == target[j - 1] ? 0 : 1;
        var best = previous[j] + 1;
        final insert = current[j - 1] + 1;
        final replace = previous[j - 1] + substitution;
        if (insert < best) best = insert;
        if (replace < best) best = replace;
        if (i > 1 &&
            j > 1 &&
            source[i - 1] == target[j - 2] &&
            source[i - 2] == target[j - 1]) {
          final swap = older[j - 2] + 1;
          if (swap < best) best = swap;
        }
        current[j] = best;
        if (best < rowMin) rowMin = best;
      }
      if (rowMin > maxDistance) return null;
      final recycle = older;
      older = previous;
      previous = current;
      current = recycle;
    }

    final distance = previous[target.length];
    if (distance > maxDistance) return null;
    return distance;
  }
}

class ScoredSuggestion<T> {
  final T item;
  final int kind;
  final int distance;
  final String title;
  final int index;

  const ScoredSuggestion(this.item, this.kind, this.distance, this.title, this.index);
}
