import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/data/mock_global_dictionary.dart';
import 'package:listicle_v2/engine/quick_add_merge.dart';
import 'package:listicle_v2/models/list_item.dart';

void main() {
  test('a checked item is suggested ahead of the same dictionary name', () {
    final personal = suggestionItemsFromList([
      ListItem(
        id: 'milk',
        title: 'Milk',
        category: 'Dairy',
        type: 'Costco',
        unit: 'gal',
        isCompleted: true,
        completedAt: DateTime(2026, 12, 8),
      ),
    ]);
    final dictionary = [
      const SmartItem(title: 'Milk', category: 'Dairy', store: 'Grocery', unit: 'gal'),
      const SmartItem(title: 'Olive Oil', category: 'Pantry', store: 'Any', unit: 'oz'),
    ];

    final suggestions = mergeQuickAddSuggestions(
      query: 'mil',
      personal: personal,
      dictionary: dictionary,
    );

    expect(suggestions.map((item) => item.title), ['Milk']);
    expect(suggestions.first.store, 'Costco');
    expect(suggestions.first.category, 'Dairy');

    final pantry = mergeQuickAddSuggestions(
      query: 'oli',
      personal: personal,
      dictionary: dictionary,
    );
    expect(pantry.map((item) => item.title), ['Olive Oil']);
  });

  test('a misspelled personal name is offered and a farther dictionary name is not', () {
    final personal = suggestionItemsFromList([
      ListItem(id: 'milk', title: 'Milk', category: 'Dairy', type: 'Costco', isCompleted: true),
    ]);

    final suggestions = mergeQuickAddSuggestions(
      query: 'mlik',
      personal: personal,
      dictionary: const [
        SmartItem(title: 'Mix', category: 'Pantry', store: 'Any', unit: 'pcs'),
      ],
    );

    expect(suggestions.map((item) => item.title), ['Milk']);
  });

  test('the list keeps one suggestion per variant and skips deleted rows', () {
    final suggestions = suggestionItemsFromList([
      ListItem(id: 'gone', title: 'Milk', isDeleted: true),
      ListItem(
        id: 'old',
        title: 'Milk',
        category: 'Dairy',
        type: 'Costco',
        isCompleted: true,
        completedAt: DateTime(2026, 12, 1),
      ),
      ListItem(
        id: 'new',
        title: 'Milk',
        category: 'Dairy',
        type: 'Costco',
        isCompleted: true,
        completedAt: DateTime(2026, 12, 8),
      ),
      ListItem(id: 'other', title: 'Milk', category: 'Dairy', type: 'Target'),
    ]);

    expect(suggestions.map((item) => '${item.title}|${item.store}'), ['Milk|Costco', 'Milk|Target']);

    final merged = mergeQuickAddSuggestions(
      query: 'mil',
      personal: suggestions,
      dictionary: const [
        SmartItem(title: 'Milk', category: 'Dairy', store: 'Grocery', unit: 'gal'),
      ],
    );
    expect(merged.map((item) => '${item.title}|${item.store}'), ['Milk|Costco', 'Milk|Target']);
  });
}
