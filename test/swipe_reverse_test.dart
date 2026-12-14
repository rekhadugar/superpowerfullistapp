import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/swipe_reverse.dart';

void main() {
  test('a reverse swipe closes once more than a fifth of that color is open', () {
    const fullGreen = 180.0;

    expect(
      SwipeReverse.engaged(offset: 36, fullReveal: fullGreen, fraction: 0.20),
      isFalse,
    );
    expect(
      SwipeReverse.engaged(offset: 40, fullReveal: fullGreen, fraction: 0.20),
      isTrue,
    );
    expect(
      SwipeReverse.peekPastClosedEdge(lockedSide: 1, proposedOffset: -80, peek: 27),
      -27,
    );
    expect(
      SwipeReverse.peekPastClosedEdge(lockedSide: -1, proposedOffset: 80, peek: 27),
      27,
    );
    expect(
      SwipeReverse.peekPastClosedEdge(lockedSide: 1, proposedOffset: -10, peek: 27),
      -10,
    );
    expect(
      SwipeReverse.peekPastClosedEdge(lockedSide: 1, proposedOffset: 50, peek: 27),
      50,
    );
  });

  test('the edit and delete colors count as one strip at 15 percent', () {
    const menu = 180.0;
    const redOnly = menu * 0.30;

    expect(
      SwipeReverse.combinedMenuEngaged(offset: -27, menuWidth: menu, fraction: 0.15),
      isTrue,
    );
    expect(
      SwipeReverse.combinedMenuEngaged(offset: -26, menuWidth: menu, fraction: 0.15),
      isFalse,
    );
    expect(
      SwipeReverse.combinedMenuEngaged(offset: -(redOnly * 0.15), menuWidth: menu, fraction: 0.15),
      isFalse,
    );
  });

  test('a rightward release closes once the combined strip is locked', () {
    expect(
      SwipeReverse.blocksCheckout(lockedSide: -1, startedOnMenu: false, velocity: 800),
      isTrue,
    );
    expect(
      SwipeReverse.blocksCheckout(lockedSide: 0, startedOnMenu: true, velocity: 800),
      isTrue,
    );
    expect(
      SwipeReverse.blocksCheckout(lockedSide: -1, startedOnMenu: false, velocity: -800),
      isFalse,
    );
    expect(
      SwipeReverse.blocksCheckout(lockedSide: 1, startedOnMenu: false, velocity: 800),
      isFalse,
    );
    expect(
      SwipeReverse.blocksCheckout(lockedSide: 0, startedOnMenu: false, velocity: 800),
      isFalse,
    );
  });
}
