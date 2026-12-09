/// Decides when a reverse swipe should close the open side instead of revealing the other one.
class SwipeReverse {
  /// True when [offset] has uncovered more than [fraction] of that side's full color.
  static bool engaged({
    required double offset,
    required double fullReveal,
    required double fraction,
  }) {
    if (fullReveal <= 0 || fraction <= 0) return false;
    return offset.abs() > fullReveal * fraction;
  }

  /// The right-side actions share one strip. [offset] is the blue and red together.
  /// [menuWidth] is that whole strip when it is fully open, not one of the colors.
  static bool combinedMenuEngaged({
    required double offset,
    required double menuWidth,
    required double fraction,
  }) {
    if (offset >= 0 || menuWidth <= 0 || fraction <= 0) return false;
    return offset.abs() >= menuWidth * fraction;
  }

  /// A rightward release closes instead of checking the item off.
  /// This still holds after the finger has crossed onto the green side.
  static bool blocksCheckout({
    required int lockedSide,
    required bool startedOnMenu,
    required double velocity,
  }) {
    if (velocity <= 0) return false;
    return lockedSide < 0 || startedOnMenu;
  }

  /// Lets a closing drag show [peek] of the other side, and no further.
  static double peekPastClosedEdge({
    required int lockedSide,
    required double proposedOffset,
    required double peek,
  }) {
    final limit = peek.abs();
    if (lockedSide > 0 && proposedOffset < -limit) return -limit;
    if (lockedSide < 0 && proposedOffset > limit) return limit;
    return proposedOffset;
  }
}
