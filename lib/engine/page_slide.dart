import 'dart:ui';

/// How a page enters, based on where it sits relative to the page it leaves.
///
/// A deeper page comes from the right. A choice lifted over the current page
/// comes from the bottom. The app comes up from sign-in. Sign-in drops in from
/// the top on the way out. Tabs move toward the tab that was tapped.
enum PageSlide {
  fromRight,
  fromLeft,
  fromBottom,
  fromTop,
}

const Duration pageSlideDuration = Duration(milliseconds: 320);

extension PageSlideMotion on PageSlide {
  Offset get enter {
    switch (this) {
      case PageSlide.fromRight:
        return const Offset(1, 0);
      case PageSlide.fromLeft:
        return const Offset(-1, 0);
      case PageSlide.fromBottom:
        return const Offset(0, 1);
      case PageSlide.fromTop:
        return const Offset(0, -1);
    }
  }

  /// The page being covered moves the other way, so the two stay edge to edge.
  Offset get exit => -enter;
}

/// The slide that is entering or leaving. The page underneath reads this so
/// both pages move together.
class PageSlideCurrent {
  static PageSlide value = PageSlide.fromRight;
}

/// Horizontal move between the Lists, Shop, and Profile tabs.
/// Index 0 is the leftmost tab. `t` is 0 at the start and 1 when the move ends.
Offset tabSlideOffset({
  required int index,
  required int from,
  required int to,
  required double t,
}) {
  if (from == to || (index != from && index != to)) return Offset.zero;
  final clamped = t.clamp(0.0, 1.0);
  final direction = to > from ? 1.0 : -1.0;
  if (index == to) return Offset((1 - clamped) * direction, 0);
  return Offset(-clamped * direction, 0);
}
