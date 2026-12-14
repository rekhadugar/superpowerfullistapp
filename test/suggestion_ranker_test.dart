import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/suggestion_ranker.dart';

void main() {
  const foods = ['Milk', 'Bread', 'Olive Oil', 'Chicken Breast', 'Silk'];

  List<String> suggest(String query, {int? limit = 8, List<String>? candidates}) {
    return SuggestionRanker.rank(
      query: query,
      candidates: candidates ?? foods,
      titleOf: (item) => item,
      limit: limit,
    );
  }

  test('an adjacent swap suggests the grocery name', () {
    expect(suggest('mlik'), ['Milk']);
  });

  test('a missing letter suggests the grocery name', () {
    expect(suggest('mlk'), ['Milk']);
  });

  test('a prefix hit stays ahead of a spelling correction', () {
    expect(suggest('mil', candidates: ['Mix', 'Milk']), ['Milk', 'Mix']);
  });

  test('a different first letter is not a correction', () {
    expect(suggest('ilk'), isEmpty);
  });

  test('a word inside the name still counts as a typed prefix', () {
    expect(suggest('oil'), ['Olive Oil']);
  });

  test('a misspelled first word still finds the full name', () {
    expect(suggest('chiken'), ['Chicken Breast']);
  });

  test('two letters do not run a spelling correction', () {
    expect(suggest('mk'), isEmpty);
  });

  test('a two-letter word is not a spelling correction', () {
    expect(suggest('usb', candidates: ['USB Cable', 'mar snackfood us']), ['USB Cable']);
    expect(suggest('usb', candidates: ['mar snackfood us']), isEmpty);
  });

  test('prefix matches fill the limit before corrections are added', () {
    final names = ['Milk', 'Millet', 'Mild Salsa', 'Mix'];
    expect(suggest('mil', candidates: names, limit: 2), ['Milk', 'Millet']);
  });
}
