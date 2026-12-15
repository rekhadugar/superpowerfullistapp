class AppConstants {
  // Strict Math-Driven Heights
  static const double headerHeight = 50.0;
  static const double baseCardHeight = 56.0;
  // The list title bar is shorter than a row. Both the name and the add field use it.
  static const double listTitleBarHeight = 44.0;
  static const double listTitleBarRadius = 2.0;
  static const double attributeRowHeight =
      25.0; // Increased to 25px for visual breathing room
  static const double nameWrapHeightStep = 22.5;
  static const double topBarHeight = 76.0;

  // Padding & Margins
  static const double cardMargin =
      0.0; // Must remain 0px to preserve O(1) scroll math
  static const double horizontalPadding = 16.0;

  // Internal Card Geometry
  static const double leadingBlockWidth = 32.0;
  static const double trailingBlockWidth = 48.0;
  static const double interElementGap = 12.0;
  // The list checkbox is a 24 circle. The slot is the icon, and the gap is the space before the title.
  static const double checkSlotWidth = 24.0;
  static const double checkTitleGap = 8.0;
  // The tap target is larger than the circle. The icon stays checkSlotWidth.
  static const double checkHitTargetScale = 1.15;
  static const double attributeIconSize = 14.0;

  // --- Sticky Header Constants ---
  static const double screenTitleFontSize = 20.0;
  static const double bodyFontSize = 16.0;
  static const double captionFontSize = 14.0;
  static const double headerFontSize = titleFontSize;
  static const double headerBottomPadding = 8.0;
  // Aisle headings sit near the left edge of the row.
  static const double sectionHeaderHorizontalPadding = 20.0;

  // --- Card Internal Layout ---
  static const double cardTopPadding = 18.0;
  static const double titleBadgeGap = 4.0;
  // A row with no pill uses the same inset above and below the name.
  static const double nameRowVerticalPadding = 12.0;
  static const double borderWidth = 1.0;
  static const int maxTitleLines = 6;
  static const double titleFontSize = 18.0;
  static const double titleLineHeight = 1.25;

  // --- Badge Layout ---
  static const double badgeHeight = 19.0;
  static const double badgeHorizontalPadding = 10.0;
  static const double badgeBorderRadius = 4.0;
  static const double badgeIconSize = 11.0;
  static const double badgeIconGap = 4.0;
  static const double badgeFontSize = captionFontSize;
  static const double badgeLetterSpacing = 0.0;
  static const double badgeLineHeight = 1.1;
  static const double tagWrapSpacing = 8.0;
  static const int maxTitleWrapSteps = 5;

  // --- Viewport Clearance ---
  static const double listTopPadding = 0.0;
  static const double listBottomClearance =
      100.0; // Standard clearance for bottom nav
  static const double batchModeBottomClearance =
      300.0; // Extended clearance when batch menu is open
  static const double snackbarBottomMargin = 16.0;
  static const double actionToastHeight = baseCardHeight * 1.5;
  static const double actionToastHorizontalPadding = horizontalPadding;

  // Edit-sheet chips. Two rows, then room is left for the add chip.
  // Horizontal chrome is the full chip, so each side is half of that.
  static const double editChipSpacing = 8.0;
  static const double editChipHorizontalChrome = 32.0;
  static const double editChipHorizontalPadding = editChipHorizontalChrome / 2;
  static const double editChipVerticalPadding = 10.0;
  static const double editChipRadius = 20.0;
  static const double editChipActionExtra = 2.0;
  static const int editChipMaxRows = 2;
  static const double editSuggestionChipRadius = 12.0;
  static const double editSuggestionChipFontSize = captionFontSize;
  static const double editSuggestionChipHorizontalPadding = 10.0;
  static const double editSuggestionChipVerticalPadding = 6.0;
  static const double editSheetMinBodyHeight = 380.0;
  static const double editSheetFieldPadding = 12.0;
  static const double editSheetGestureClearance = 16.0;
  static const double editSheetMaxHeightFraction = 0.90;
  static const double editSheetTopRadius = 24.0;
  // A suggestion card or quick-add overlay rises this far as it fades in.
  static const double appearSlide = 12.0;
  static const double editFieldHeight = 64.0;
  static const double editFieldRadius = 12.0;
  // Selection cards float. Edit fields keep the tighter radius above.
  static const double surfaceRadius = 18.0;
  // Quick add suggestions. Shorter than a list row. The name stays the row title and the pills stay captions.
  static const double suggestionRowVerticalPadding = 4.0;
  static const double suggestionAddIconPadding = 2.0;
  // The bottom bar floats above the screen edge.
  static const double navBarHeight = 64.0;
  static const double navBarRadius = 22.0;
  static const double navBarFloatGap = 10.0;
  static const double navBarItemHorizontalPadding = 8.0;
  static const double navBarItemVerticalPadding = 6.0;
  static const double listMarkSize = 36.0;
  // Lists page cards sit close together. The two actions under them are pills.
  static const double listSelectionCardGap = 4.0;
  static const double listSelectionPillHeight = 48.0;
  static const double listSelectionPillRadius = 24.0;
  static const double listSelectionPillGap = 8.0;
  static const double editFieldHorizontalPadding = 16.0;
}

class AppPhysics {
  // 1. Core Layout & Thresholds (TWEAK THESE)
  static const double menuWidth = 0.45; // How far the menu opens initially
  static const double swipeExecuteThreshold =
      0.60; // Distance required to trigger left-swipe Delete
  static const double checkoutThreshold =
      0.45; // Distance required to trigger right-swipe Checkout
  // A reverse swipe closes when more than this share of the open color is showing.
  static const double reverseCloseFraction = 0.20;
  // The right side is edit and delete together. 15% of that combined strip closes instead of checking off.
  static const double menuReverseCloseFraction = 0.15;
  // The close then shows this share of the other side before snapping shut.
  static const double reversePeekFraction = 0.15;

  static const double deleteSlotRatio = 0.30; // Initial size of the Red box
  static const double editSlotRatio = 0.70; // Initial size of the Blue box

  // 2. Friction & Resistance (TWEAK THESE)
  static const double frictionYield =
      0.50; // Rubber-banding when dragged past thresholds (1.0 = slippery, 0.1 = stiff)
  static const double momentumMultiplier =
      0.06; // Translates flick velocity into projected distance

  // 3. Elastic Spring Physics (For snapping back or opening menu)
  static const double springMass = 1.0;
  static const double springStiffness = 400.0;
  static const double springDamping = 28.0;

  // 4. Glide Physics (For exiting the screen)
  static const double glideStiffness = 120.0;
  static const double glideDamping = 20.0;
}

// --- NEW: The Fluid Geometry Engine ---
// Projects scaled boundaries based on the ThemeProvider's multiplier
class FluidGeometry {
  final double scale;
  const FluidGeometry(this.scale);

  // Core Heights
  double get headerHeight => AppConstants.headerHeight * scale;
  double get sectionHeaderHorizontalPadding =>
      AppConstants.sectionHeaderHorizontalPadding * scale;
  double get baseCardHeight => AppConstants.baseCardHeight * scale;
  double get listTitleBarHeight => AppConstants.listTitleBarHeight * scale;
  double get listTitleBarRadius => AppConstants.listTitleBarRadius * scale;
  double get attributeRowHeight => AppConstants.attributeRowHeight * scale;
  double get nameWrapHeightStep => AppConstants.nameWrapHeightStep * scale;
  double get cardTopPadding => AppConstants.cardTopPadding * scale;
  double get titleBadgeGap => AppConstants.titleBadgeGap * scale;
  double get nameRowVerticalPadding =>
      AppConstants.nameRowVerticalPadding * scale;

  double titleTextHeight(int nWrap) =>
      (AppConstants.titleFontSize * AppConstants.titleLineHeight * scale) +
      (nWrap * nameWrapHeightStep);

  double titleRowHeight(int nWrap) {
    final textHeight = titleTextHeight(nWrap);
    return textHeight > iconSize ? textHeight : iconSize;
  }

  /// Space above the name, the name row, and the short gap before the shop or category pill.
  double itemNameBandHeight(int nWrap) =>
      cardTopPadding + titleRowHeight(nWrap) + titleBadgeGap;

  /// Top inset while pills ease between the compact row and the open row.
  /// [reveal] is 1 when the pills are open and 0 when they are compact.
  double revealedNameTop(double reveal) =>
      nameRowVerticalPadding +
      (cardTopPadding - nameRowVerticalPadding) * reveal;

  /// Bottom inset for that same ease. It grows as the pills close.
  double revealedNameBottom(double reveal) =>
      nameRowVerticalPadding * (1 - reveal);

  /// Painted card height. [pillReveal] is 1 when pills are open and 0 when compact.
  /// A row with nothing under the name stays one height.
  double listItemHeight({
    required int nWrap,
    required bool showContextBadge,
    required bool showTagRows,
    required int nTagRows,
    double pillReveal = 1,
  }) {
    final reveal = (showContextBadge || showTagRows)
        ? pillReveal.clamp(0.0, 1.0)
        : 0.0;
    var height =
        revealedNameTop(reveal) +
        titleRowHeight(nWrap) +
        revealedNameBottom(reveal);
    height += titleBadgeGap * reveal;
    if (showContextBadge) height += attributeRowHeight * reveal;
    if (showTagRows) height += nTagRows * attributeRowHeight * reveal;
    return height + AppConstants.cardMargin;
  }

  // Layout Blocks & Margins
  double get suggestionRowVerticalPadding =>
      AppConstants.suggestionRowVerticalPadding * scale;
  double get suggestionAddIconPadding =>
      AppConstants.suggestionAddIconPadding * scale;
  double get horizontalPadding => AppConstants.horizontalPadding * scale;
  double get leadingBlockWidth => AppConstants.leadingBlockWidth * scale;
  double get trailingBlockWidth => AppConstants.trailingBlockWidth * scale;
  double get interElementGap => AppConstants.interElementGap * scale;
  double get checkSlotWidth => AppConstants.checkSlotWidth * scale;
  double get checkTitleGap => AppConstants.checkTitleGap * scale;
  double get checkHitTargetWidth =>
      checkSlotWidth * AppConstants.checkHitTargetScale;

  double checkHitTargetHeight(int nWrap) =>
      titleRowHeight(nWrap) * AppConstants.checkHitTargetScale;

  // Badges & Icons
  double get badgeHeight => AppConstants.badgeHeight * scale;
  double get badgeHorizontalPadding =>
      AppConstants.badgeHorizontalPadding * scale;
  double get badgeIconSize => AppConstants.badgeIconSize * scale;
  double get badgeIconGap => AppConstants.badgeIconGap * scale;
  double get attributeIconSize => AppConstants.attributeIconSize * scale;
  double get iconSize => 24.0 * scale;

  /// How far a pill must move right so its icon starts on the item name's first letter.
  double get pillIconNameOffset =>
      checkSlotWidth + checkTitleGap - badgeHorizontalPadding;

  double titleAvailableWidth(double viewportWidth) {
    return viewportWidth -
        (horizontalPadding * 2) -
        checkSlotWidth -
        checkTitleGap;
  }

  double tagAvailableWidth(double viewportWidth) {
    return viewportWidth - (horizontalPadding * 2) - pillIconNameOffset;
  }
}
