import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/aisle_path.dart';

void main() {
  const defaults = ['Produce', 'Dairy', 'Everything Else'];

  test('a store with no custom route uses the category order', () {
    expect(resolveAislePath(defaultOrder: defaults), defaults);
  });

  test('a custom route is kept and new categories are appended', () {
    final path = resolveAislePath(
      defaultOrder: defaults,
      savedOrder: ['Dairy', 'Produce', 'Frozen'],
    );

    expect(path, ['Dairy', 'Produce', 'Everything Else']);
  });

  test('route comparison is case insensitive and sinks unknown aisles', () {
    final path = ['Dairy', 'Produce'];
    expect(compareByAislePath('produce', 'DAIRY', path), greaterThan(0));
    expect(compareByAislePath('Bakery', 'Dairy', path), greaterThan(0));
  });

  test('renaming a store keeps its route', () {
    final paths = renameAisleStore({'costco': defaults}, 'Costco', 'Costco Wholesale');
    expect(paths.containsKey('costco'), isFalse);
    expect(paths['costco wholesale'], defaults);
  });

  test('renaming a category updates every store route', () {
    final paths = renameAisleCategory({
      'costco': ['Produce', 'Dairy'],
      'target': ['Dairy', 'Produce'],
    }, 'Produce', 'Fresh Produce');

    expect(paths['costco'], ['Fresh Produce', 'Dairy']);
    expect(paths['target'], ['Dairy', 'Fresh Produce']);
  });
}
