/// Ranks suggestion titles for quick add and the edit sheet.
///
/// A name comes first when it, or one of its words, starts with the query.
/// Remaining room can be filled by a spelling correction: one edit for a query
/// of 3 to 5 letters, two edits from 6 letters up. The compared word has to
/// start with the same letter. An adjacent swap counts as one edit.
class SuggestionRanker {
  static const int minLengthForCorrection = 3;
  static const int singleEditUntilLength = 6;
  static const int correctionLimit = 8;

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
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      if (limit == null) return List<T>.from(candidates);
      return candidates.take(limit).toList();
    }

    final direct = <T>[];
    final corrections = <_Correction<T>>[];
    final budget = correctionBudget(normalized);

    for (var index = 0; index < candidates.length; index++) {
      final item = candidates[index];
      final title = titleOf(item).trim().toLowerCase();
      if (title.isEmpty) continue;
      if (_isDirectHit(title, normalized)) {
        direct.add(item);
        continue;
      }
      if (budget == 0) continue;
      final distance = _correctionDistance(title, normalized, budget);
      if (distance == null || distance == 0) continue;
      corrections.add(_Correction(item, distance, index));
    }

    corrections.sort((a, b) {
      final byDistance = a.distance.compareTo(b.distance);
      if (byDistance != 0) return byDistance;
      return a.index.compareTo(b.index);
    });

    final results = <T>[];
    for (final item in direct) {
      if (limit != null && results.length >= limit) return results;
      results.add(item);
    }

    final room = limit == null ? correctionLimit : limit - results.length;
    final fuzzyCount = room < corrections.length ? room : corrections.length;
    for (var i = 0; i < fuzzyCount; i++) {
      if (room <= 0) break;
      results.add(corrections[i].item);
    }
    return results;
  }

  static bool _isDirectHit(String title, String query) {
    if (title.startsWith(query)) return true;
    for (final word in title.split(RegExp(r'\s+'))) {
      if (word.startsWith(query)) return true;
    }
    return false;
  }

  static int? _correctionDistance(String title, String query, int budget) {
    int? best;
    void consider(String candidate) {
      if (candidate.isEmpty || candidate[0] != query[0]) return;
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

class _Correction<T> {
  final T item;
  final int distance;
  final int index;

  const _Correction(this.item, this.distance, this.index);
}
