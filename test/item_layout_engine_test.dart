import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/item_layout_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a short title with no tags uses one title line and no tag rows', () {
    final metrics = ItemLayoutEngine.measure(
      title: 'Milk',
      tags: const [],
      viewportWidth: 400,
      textScale: 1,
    );

    expect(metrics, isNotNull);
    expect(metrics!.nWrap, 0);
    expect(metrics.nTagRows, 0);
  });

  test('the same title measures the same wrap for a list and a shopping trip', () {
    const title = 'A very long grocery name that should wrap onto another line in a narrow row';
    final list = ItemLayoutEngine.measure(
      title: title,
      tags: const ['Organic'],
      viewportWidth: 320,
      textScale: 1,
    );
    final shopping = ItemLayoutEngine.measure(
      title: title,
      tags: const ['Organic'],
      viewportWidth: 320,
      textScale: 1,
    );

    expect(shopping, isNotNull);
    expect(list, isNotNull);
    expect(shopping!.nWrap, list!.nWrap);
    expect(shopping.nTagRows, list.nTagRows);
    expect(list.nTagRows, greaterThan(0));
  });
}
