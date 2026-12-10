import 'package:flutter/painting.dart';

import '../theme/app_constants.dart';

/// A filtered store or category list, plus a name the shopper can add.
class AxisChoiceQuery {
  final List<String> matches;
  final String? addition;

  const AxisChoiceQuery({required this.matches, this.addition});
}

/// Builds the choices shown on the item edit sheet.
class EditChoiceEngine {
  static const List<String> starterUnits = ['pcs', 'lbs', 'oz', 'gal', 'pk', 'box', 'bag'];
  static const List<String> starterTags = ['urgent', 'vegan', 'organic', 'low sodium', 'bulk'];
  static const Set<String> placeholders = {'Any', 'Everything Else'};
  static const int maxTagSuggestions = 15;
  static const String addChipLabel = '+ Add';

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

  /// Filters [choices] in their current order. [addition] is the trimmed query
  /// when that name is not already in the list, ignoring case.
  static AxisChoiceQuery filterAxisChoices({
    required List<String> choices,
    required String query,
  }) {
    final clean = query.trim();
    if (clean.isEmpty) {
      return AxisChoiceQuery(matches: List<String>.from(choices));
    }
    final needle = clean.toLowerCase();
    final matches = <String>[
      for (final choice in choices)
        if (choice.toLowerCase().contains(needle)) choice,
    ];
    final exact = choices.any((choice) => choice.toLowerCase() == needle);
    return AxisChoiceQuery(matches: matches, addition: exact ? null : clean);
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
}
