import 'package:flutter/painting.dart';

import '../theme/app_constants.dart';
import 'dictionary_key.dart';
import 'store_match.dart';
import 'suggestion_ranker.dart';

/// One past use of a store or category, on this account.
class AxisUse {
  final String title;
  final String label;
  final bool checkedOff;

  const AxisUse({
    required this.title,
    required this.label,
    this.checkedOff = false,
  });
}

/// A filtered store or category list, plus a name the shopper can add.
class AxisChoiceQuery {
  final List<String> matches;
  final String? addition;

  const AxisChoiceQuery({required this.matches, this.addition});
}

class _AxisScore {
  final int band;
  final int distance;

  const _AxisScore(this.band, this.distance);
}

class _AxisHit {
  final String label;
  final int band;
  final int distance;
  final int index;

  const _AxisHit(this.label, this.band, this.distance, this.index);
}

/// Builds the choices shown on the item edit sheet.
class EditChoiceEngine {
  static const List<String> starterUnits = ['pcs', 'lbs', 'oz', 'gal', 'pk', 'box', 'bag'];
  static const List<String> starterTags = ['urgent', 'vegan', 'organic', 'low sodium', 'bulk'];
  static const Set<String> placeholders = {'Any', 'Everything Else'};
  static const int maxTagSuggestions = 15;
  static const int axisShortlistLimit = 5;
  static const String addChipLabel = '+ Add';
  static const String viewAllLabel = 'View all';

  /// Keeps [previous] order and appends new choices.
  /// [pinSelected] moves the current choice to the front. Placeholders are left out.
  static List<String> axisRow({
    required List<String> previous,
    required List<String> available,
    required String selected,
    required bool pinSelected,
  }) {
    final next = <String>[];
    for (final label in previous) {
      if (label.isEmpty || placeholders.contains(label) || next.contains(label)) continue;
      if (available.contains(label) || label == selected) next.add(label);
    }
    for (final label in available) {
      if (label.isNotEmpty && !placeholders.contains(label) && !next.contains(label)) {
        next.add(label);
      }
    }
    final chosen = selected.trim();
    if (chosen.isEmpty || placeholders.contains(chosen)) return next;
    if (!next.contains(chosen)) next.insert(0, chosen);
    if (pinSelected) {
      next.remove(chosen);
      next.insert(0, chosen);
    }
    return next;
  }

  /// Filters [choices]. An empty query keeps the current order.
  /// A typed name stays in [addition] until it matches a choice, ignoring case.
  /// Close spellings stay in [matches]: a name that contains the query, a query
  /// that starts with a name of 4 or more letters, and the same edit budget as
  /// quick add. A short query can also match the start of a longer name, so
  /// `KRI` still finds `Kroger`.
  static AxisChoiceQuery filterAxisChoices({
    required List<String> choices,
    required String query,
  }) {
    final clean = query.trim();
    if (clean.isEmpty) {
      return AxisChoiceQuery(matches: List<String>.from(choices));
    }
    final needle = clean.toLowerCase();
    final foldedQuery = foldStoreText(clean);
    final compactQuery = _compactChoice(clean);
    final hits = <_AxisHit>[];
    for (var index = 0; index < choices.length; index++) {
      final score = _scoreAxisChoice(
        choice: choices[index],
        needle: needle,
        foldedQuery: foldedQuery,
        compactQuery: compactQuery,
      );
      if (score == null) continue;
      hits.add(_AxisHit(choices[index], score.band, score.distance, index));
    }
    hits.sort((a, b) {
      final byBand = a.band.compareTo(b.band);
      if (byBand != 0) return byBand;
      final byDistance = a.distance.compareTo(b.distance);
      if (byDistance != 0) return byDistance;
      return a.index.compareTo(b.index);
    });
    final exact = choices.any((choice) => choice.toLowerCase() == needle);
    return AxisChoiceQuery(
      matches: [for (final hit in hits) hit.label],
      addition: exact ? null : clean,
    );
  }

  static _AxisScore? _scoreAxisChoice({
    required String choice,
    required String needle,
    required String foldedQuery,
    required String compactQuery,
  }) {
    final folded = foldStoreText(choice);
    final compact = _compactChoice(choice);
    if (choice.toLowerCase() == needle) return const _AxisScore(0, 0);
    if (compact.isNotEmpty && compact == compactQuery) return const _AxisScore(1, 0);
    if (foldedQuery.isNotEmpty &&
        (folded.startsWith(foldedQuery) || (compactQuery.isNotEmpty && compact.startsWith(compactQuery)))) {
      return const _AxisScore(2, 0);
    }
    if (foldedQuery.isNotEmpty) {
      for (final word in folded.split(RegExp(r'[^a-z0-9]+'))) {
        if (word.isNotEmpty && word.startsWith(foldedQuery)) return const _AxisScore(3, 0);
      }
    }
    if (compact.length >= 4 && compactQuery.startsWith(compact)) return const _AxisScore(4, 0);
    if (foldedQuery.isNotEmpty && folded.contains(foldedQuery)) return const _AxisScore(5, 0);

    final budget = SuggestionRanker.correctionBudget(compactQuery);
    if (budget == 0 || compact.isEmpty || compactQuery.isEmpty) return null;
    if (compact[0] != compactQuery[0]) return null;
    if (compact.length >= SuggestionRanker.minLengthForCorrection) {
      final full = SuggestionRanker.boundedDamerau(compact, compactQuery, budget);
      if (full != null && full > 0) return _AxisScore(6, full);
    }
    if (compact.length > compactQuery.length &&
        compactQuery.length >= SuggestionRanker.minLengthForCorrection) {
      final head = compact.substring(0, compactQuery.length);
      final leading = SuggestionRanker.boundedDamerau(head, compactQuery, budget);
      if (leading != null && leading > 0) return _AxisScore(7, leading);
    }
    return null;
  }

  static String _compactChoice(String value) {
    return foldStoreText(value).replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  static List<String> appendUnique(List<String> base, Iterable<String> values, {required Set<String> excluded}) {
    final results = List<String>.from(base);
    for (final value in values) {
      if (value.isNotEmpty && !excluded.contains(value) && !results.contains(value)) {
        results.add(value);
      }
    }
    return results;
  }

  static List<String> units(Iterable<String> discovered) {
    final dynamicUnits = <String>[];
    for (final unit in discovered) {
      if (unit.isNotEmpty && !starterUnits.contains(unit) && !dynamicUnits.contains(unit)) {
        dynamicUnits.add(unit);
      }
    }
    return [...starterUnits, ...dynamicUnits];
  }

  static List<String> popularTags({
    required Iterable<String> dictionaryTags,
    required Iterable<String> itemTags,
  }) {
    final tags = <String>{...starterTags, ...dictionaryTags, ...itemTags};
    return tags.take(maxTagSuggestions).toList();
  }

  static List<String> chipsThatFit({
    required List<String> labels,
    required double maxWidth,
    required TextStyle style,
  }) {
    final fitting = <String>[];
    var currentX = 0.0;
    var currentRow = 1;
    final painter = TextPainter(textDirection: TextDirection.ltr);

    double measureWidth(String text, {bool isAction = false}) {
      painter.text = TextSpan(text: text, style: style);
      painter.layout();
      final extra = isAction ? AppConstants.editChipActionExtra : 0.0;
      return painter.width + AppConstants.editChipHorizontalChrome + extra;
    }

    final addWidth = measureWidth(addChipLabel, isAction: true);

    for (final label in labels) {
      final itemWidth = measureWidth(label);

      if (currentX + itemWidth > maxWidth) {
        currentRow++;
        currentX = 0;
      }

      if (currentRow == AppConstants.editChipMaxRows) {
        if (currentX + itemWidth + AppConstants.editChipSpacing + addWidth > maxWidth) {
          break;
        }
      } else if (currentRow > AppConstants.editChipMaxRows) {
        break;
      }

      fitting.add(label);
      currentX += itemWidth + AppConstants.editChipSpacing;
    }

    return fitting;
  }

  /// Names from [labels] that appear as whole words in [title].
  /// A longer name stays ahead of a shorter one inside it.
  static List<String> labelsInTitle(String title, List<String> labels) {
    final result = <String>[];
    for (final hit in findStoreHits(title, labels)) {
      _addLabel(result, hit.configuredName);
    }
    return result;
  }

  /// At most [limit] choices. [anchor] stays first, even after it is cleared.
  /// [keywordLabels] come next, then check-offs of this title, then other uses
  /// of this title, then the labels this account uses most.
  static List<String> choiceRow({
    required String anchor,
    required String title,
    required List<String> keywordLabels,
    required List<AxisUse> uses,
    List<String> preferred = const [],
    int limit = axisShortlistLimit,
  }) {
    final ranked = <String>[];
    for (final label in keywordLabels) {
      _addLabel(ranked, _spell(label, preferred));
    }

    final key = dictionaryKey(title);
    final checked = <String, int>{};
    final same = <String, int>{};
    final all = <String, int>{};
    for (final use in uses) {
      final label = _spell(use.label, preferred);
      if (_isPlaceholder(label)) continue;
      all[label] = (all[label] ?? 0) + 1;
      if (key.isNotEmpty && dictionaryKey(use.title) == key) {
        same[label] = (same[label] ?? 0) + 1;
        if (use.checkedOff) checked[label] = (checked[label] ?? 0) + 1;
      }
    }
    for (final label in _byCount(checked)) {
      _addLabel(ranked, label);
    }
    for (final label in _byCount(same)) {
      _addLabel(ranked, label);
    }
    for (final label in _byCount(all)) {
      _addLabel(ranked, label);
    }

    return _cap(anchor: _spell(anchor, preferred), ranked: ranked, limit: limit);
  }

  /// Puts a new choice from the full page at the front. A choice already
  /// on the row stays where it is.
  static List<String> revealChoice({
    required String value,
    required List<String> labels,
    int limit = axisShortlistLimit,
  }) {
    final clean = value.trim();
    if (_isPlaceholder(clean)) return List<String>.from(labels);
    if (labels.any((label) => label.toLowerCase() == clean.toLowerCase())) {
      return List<String>.from(labels);
    }
    return _cap(anchor: clean, ranked: labels, limit: limit);
  }

  /// Renames [original] inside [tags]. An empty name removes it.
  /// A name already on the item removes the edited copy.
  static List<String> replaceTag(List<String> tags, String original, String next) {
    final index = tags.indexOf(original);
    if (index < 0) return List<String>.from(tags);
    final clean = next.trim().toLowerCase();
    final updated = List<String>.from(tags);
    if (clean.isEmpty || (clean != original && updated.contains(clean))) {
      updated.removeAt(index);
      return updated;
    }
    updated[index] = clean;
    return updated;
  }

  static String _spell(String label, List<String> preferred) {
    final clean = label.trim();
    if (clean.isEmpty) return '';
    for (final name in preferred) {
      if (name.trim().toLowerCase() == clean.toLowerCase()) return name.trim();
    }
    return clean;
  }

  static bool _isPlaceholder(String label) {
    final lower = label.trim().toLowerCase();
    return lower.isEmpty || lower == 'any' || lower == 'everything else';
  }

  static void _addLabel(List<String> labels, String label) {
    final clean = label.trim();
    if (_isPlaceholder(clean)) return;
    if (labels.any((existing) => existing.toLowerCase() == clean.toLowerCase())) return;
    labels.add(clean);
  }

  static List<String> _byCount(Map<String, int> counts) {
    final entries = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        if (byCount != 0) return byCount;
        return a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });
    return [for (final entry in entries) entry.key];
  }

  static List<String> _cap({
    required String anchor,
    required List<String> ranked,
    required int limit,
  }) {
    final result = <String>[];
    _addLabel(result, anchor);
    for (final label in ranked) {
      if (result.length >= limit) break;
      _addLabel(result, label);
    }
    return result;
  }
}
