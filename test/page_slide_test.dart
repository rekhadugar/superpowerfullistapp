import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/page_slide.dart';

void main() {
  test('a deeper page enters from the right and the page under it leaves left', () {
    expect(PageSlide.fromRight.enter, const Offset(1, 0));
    expect(PageSlide.fromRight.exit, const Offset(-1, 0));
  });

  test('a lifted choice enters from the bottom and leaves downward', () {
    expect(PageSlide.fromBottom.enter, const Offset(0, 1));
    expect(PageSlide.fromBottom.exit, const Offset(0, -1));
  });

  test('tabs slide toward the tapped tab', () {
    expect(tabSlideOffset(index: 1, from: 0, to: 1, t: 0), const Offset(1, 0));
    expect(tabSlideOffset(index: 0, from: 0, to: 1, t: 0), Offset.zero);
    expect(tabSlideOffset(index: 1, from: 0, to: 1, t: 1), Offset.zero);
    expect(tabSlideOffset(index: 0, from: 0, to: 1, t: 1), const Offset(-1, 0));
    expect(tabSlideOffset(index: 0, from: 2, to: 0, t: 0), const Offset(-1, 0));
    expect(tabSlideOffset(index: 2, from: 2, to: 0, t: 1), const Offset(1, 0));
    expect(tabSlideOffset(index: 1, from: 0, to: 0, t: 0.5), Offset.zero);
  });
}
