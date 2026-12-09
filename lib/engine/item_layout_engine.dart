import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import 'sort_mode_engine.dart';

class ItemLayoutMetrics {
  final int nWrap;
  final int nTagRows;

  const ItemLayoutMetrics({required this.nWrap, required this.nTagRows});
}

/// Measures how many title and tag rows a card needs.
/// The list and Shop Mode both use this so a geometry change lands in both places.
class ItemLayoutEngine {
  /// The store pill is the context badge only while the list is grouped by category.
  /// "Any" means no store, so that pill is omitted and its row is not counted.
  static bool showsContextBadge(SortMode sortMode, String store) {
    if (sortMode != SortMode.categories) return true;
    final name = store.trim().toLowerCase();
    return name.isNotEmpty && name != 'any';
  }

  static bool showsTagRows(List<String> tags, int nTagRows) => tags.isNotEmpty && nTagRows > 0;

  static ItemLayoutMetrics? measure({
    required String title,
    required List<String> tags,
    required double viewportWidth,
    required double textScale,
  }) {
    final geometry = FluidGeometry(textScale);
    final titleAvailableWidth = geometry.titleAvailableWidth(viewportWidth);
    final tagAvailableWidth = geometry.tagAvailableWidth(viewportWidth);
    if (titleAvailableWidth <= 0) return null;

    return ItemLayoutMetrics(
      nWrap: _titleWraps(title, titleAvailableWidth, textScale),
      nTagRows: _tagRows(tags, tagAvailableWidth, geometry, textScale),
    );
  }

  static int _titleWraps(String title, double maxWidth, double textScale) {
    final painter = TextPainter(
      text: TextSpan(
        text: title,
        style: const TextStyle(
          fontSize: AppConstants.titleFontSize,
          height: AppConstants.titleLineHeight,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: AppConstants.maxTitleLines,
      textScaler: TextScaler.linear(textScale),
    )..layout(maxWidth: maxWidth);

    final int lineCount = painter.didExceedMaxLines
        ? AppConstants.maxTitleLines
        : painter.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: title.length)).isNotEmpty
            ? (painter.height / (AppConstants.titleFontSize * AppConstants.titleLineHeight * textScale)).round()
            : 1;

    return (lineCount - 1).clamp(0, AppConstants.maxTitleWrapSteps);
  }

  static int _tagRows(List<String> tags, double maxWidth, FluidGeometry geometry, double textScale) {
    if (tags.isEmpty || maxWidth <= 0) return 0;

    var rows = 1;
    var lineWidth = 0.0;
    for (final tag in tags) {
      final painter = TextPainter(
        text: TextSpan(text: tag, style: _badgeStyle),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.linear(textScale),
      )..layout();

      final badgeWidth = painter.width +
          (geometry.badgeHorizontalPadding * 2) +
          geometry.badgeIconSize +
          geometry.badgeIconGap;

      if (lineWidth == 0.0) {
        lineWidth = badgeWidth;
      } else if (lineWidth + AppConstants.tagWrapSpacing + badgeWidth > maxWidth) {
        rows++;
        lineWidth = badgeWidth;
      } else {
        lineWidth += AppConstants.tagWrapSpacing + badgeWidth;
      }
    }
    return rows;
  }

  static const TextStyle _badgeStyle = TextStyle(
    fontSize: AppConstants.badgeFontSize,
    fontWeight: FontWeight.w600,
    letterSpacing: AppConstants.badgeLetterSpacing,
    height: AppConstants.badgeLineHeight,
  );
}
