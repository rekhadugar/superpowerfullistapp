import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/shopping_mode_engine.dart';

void main() {
  test('checking off at a named store remembers that store', () {
    final locations = ShoppingModeEngine.withLearnedStore(const ['Target'], 'Costco');

    expect(locations, ['Target', 'Costco']);
  });

  test('Any does not become a learned store', () {
    final locations = ShoppingModeEngine.withLearnedStore(const ['Target'], 'Any');

    expect(locations, ['Target']);
  });

  test('a store already learned is not added again', () {
    final locations = ShoppingModeEngine.withLearnedStore(const ['Costco'], 'costco');

    expect(locations, ['Costco']);
  });
}
