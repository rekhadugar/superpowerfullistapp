import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/data/mock_global_dictionary.dart';
import 'package:listicle_v2/engine/suggestion_collapse.dart';

SmartItem _milk(String category) => SmartItem(
  title: 'Milk',
  category: category,
  store: 'Any',
  unit: 'pcs',
);

void main() {
  test('identical names collapse to one suggestion', () {
    final result = collapseSuggestionsByTitle([
      _milk('Dairy and Egg Products'),
      _milk('Dairy and Egg Products'),
      _milk('Beverages'),
      SmartItem(title: 'Milk chocolate', category: 'Sweets', store: 'Any', unit: 'pcs'),
    ]);

    expect(result.map((item) => item.title), ['Milk', 'Milk chocolate']);
    expect(result.first.category, 'Dairy and Egg Products');
  });

  test('the limit applies after names are collapsed', () {
    final result = collapseSuggestionsByTitle([
      _milk('Dairy'),
      _milk('Dairy'),
      SmartItem(title: 'Millet', category: 'Cereal', store: 'Any', unit: 'pcs'),
    ], limit: 1);

    expect(result, hasLength(1));
    expect(result.single.title, 'Milk');
  });
}
