import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/default_sort.dart';
import 'package:listicle_v2/engine/sort_mode_engine.dart';

void main() {
  test('a missing type default is the original grouping', () {
    expect(sortModeFromKey(null), SortMode.categories);
    expect(sortModeFromKey('nope'), SortMode.categories);
  });

  test('a saved type default round-trips', () {
    for (final mode in SortMode.values) {
      expect(sortModeFromKey(sortModeKey(mode)), mode);
    }
  });

  test('an open list keeps its own sort', () {
    expect(openListSort(savedListKey: null), SortMode.categories);
    expect(openListSort(savedListKey: 'az'), SortMode.az);
    expect(sortForNewList(SortMode.az), SortMode.az);
  });

  test('labels use the type axis names', () {
    expect(
      sortModeLabel(SortMode.types, axis1Label: 'Stores', axis2Label: 'Categories'),
      'Stores',
    );
    expect(
      sortModeLabel(SortMode.categories, axis1Label: 'Stores', axis2Label: 'Categories'),
      'Categories',
    );
    expect(
      sortModeLabel(SortMode.az, axis1Label: 'Stores', axis2Label: 'Categories'),
      'A-Z',
    );
    expect(
      sortModeLabel(SortMode.customFlat, axis1Label: 'Platform', axis2Label: 'Genre'),
      'Custom Layout',
    );
  });
}
