import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/cloud_result.dart';
import 'package:listicle_v2/engine/dictionary_key.dart';
import 'package:listicle_v2/models/list_item.dart';

void main() {
  CloudCategoryResult resultFor(String title) {
    return CloudCategoryResult(
      applied: true,
      dictionaryKey: dictionaryKey(title),
      category: 'Electronics & Tech',
      cleanTitle: 'PlayStation 5',
      extractedTags: const ['1 TB Model', 'Wherever its cheaper'],
    );
  }

  ListItem item({
    String title = 'Playstation 5 1 TB Model',
    String? source = 'fallback_miss',
    bool deleted = false,
    double quantity = 1,
    List<String> tags = const ['gift'],
  }) {
    return ListItem(
      id: '1',
      title: title,
      attributeRows: tags,
      type: 'Any',
      category: 'Everything Else',
      quantity: quantity,
      categorizationSource: source,
      isDeleted: deleted,
    );
  }

  bool accept(ListItem current, {bool exists = true, CloudCategoryResult? cloud}) {
    return shouldApplyCloudResult(
      itemExists: exists,
      isDeleted: current.isDeleted,
      categorizationSource: current.categorizationSource,
      currentTitle: current.title,
      result: cloud ?? resultFor(current.title),
    );
  }

  test('a miss with the same key accepts the cloud aisle, title, and tags', () {
    final current = item(quantity: 2.5);
    final result = resultFor(current.title);
    expect(accept(current, cloud: result), isTrue);
    final updated = applyCloudResult(current, result);
    expect(updated.title, 'PlayStation 5');
    expect(updated.category, 'Electronics & Tech');
    expect(updated.categorizationSource, 'cloud_llm');
    expect(updated.quantity, 2.5);
    expect(updated.attributeRows, ['gift', '1 TB Model', 'Wherever its cheaper']);
  });

  test('a deleted item, a title edit, or a manual aisle discards the result', () {
    final result = resultFor('Playstation 5 1 TB Model');
    expect(accept(item(), exists: false, cloud: result), isFalse);
    expect(accept(item(deleted: true), cloud: result), isFalse);
    expect(accept(item(title: 'Xbox Series X'), cloud: result), isFalse);
    expect(accept(item(source: 'manual'), cloud: result), isFalse);
    expect(accept(item(source: 'fallback_gibberish'), cloud: result), isFalse);
    expect(accept(item(source: 'dictionary'), cloud: result), isFalse);
    expect(
      accept(item(), cloud: const CloudCategoryResult(
        applied: false,
        dictionaryKey: 'playstation 5',
        category: 'Electronics & Tech',
        cleanTitle: 'PlayStation 5',
        extractedTags: [],
      )),
      isFalse,
    );
  });

  test('a cloud tag that names a store becomes the store when the item is still Any', () {
    final updated = applyCloudResult(
      item(tags: const ['gift']),
      const CloudCategoryResult(
        applied: true,
        dictionaryKey: 'playstation 5 1 tb model',
        category: 'Electronics & Tech',
        cleanTitle: 'PlayStation 5',
        extractedTags: ['Woodmans', '1 TB'],
      ),
      knownStores: const ["Woodman's", 'Target'],
    );
    expect(updated.type, "Woodman's");
    expect(updated.attributeRows, ['gift', '1 TB']);

    final kept = applyCloudResult(
      item(tags: const []).copyWith(type: 'Target'),
      const CloudCategoryResult(
        applied: true,
        dictionaryKey: 'playstation 5 1 tb model',
        category: 'Electronics & Tech',
        cleanTitle: 'PlayStation 5',
        extractedTags: ['Woodmans'],
      ),
      knownStores: const ["Woodman's"],
    );
    expect(kept.type, 'Target');
    expect(kept.attributeRows, ['Woodmans']);
  });

  test('a cloud tag promotes a store only when the dictionary guard allows it', () {
    const stores = ['Sprouts', 'Apple', "Woodman's"];
    const keys = {'sprout', 'apple', 'apple juice'};

    final bare = applyCloudResult(
      item(tags: const []),
      const CloudCategoryResult(
        applied: true,
        dictionaryKey: 'milk',
        category: 'Dairy & Eggs',
        cleanTitle: 'Milk',
        extractedTags: ['Sprouts'],
      ),
      knownStores: stores,
      dictionaryKeys: keys,
    );
    expect(bare.type, 'Any');
    expect(bare.attributeRows, ['Sprouts']);

    final cued = applyCloudResult(
      item(tags: const []),
      const CloudCategoryResult(
        applied: true,
        dictionaryKey: 'milk',
        category: 'Dairy & Eggs',
        cleanTitle: 'Milk',
        extractedTags: ['from Sprouts'],
      ),
      knownStores: stores,
      dictionaryKeys: keys,
    );
    expect(cued.type, 'Sprouts');
    expect(cued.attributeRows, isEmpty);

    final phrase = applyCloudResult(
      item(tags: const []),
      const CloudCategoryResult(
        applied: true,
        dictionaryKey: 'apple juice',
        category: 'Beverages',
        cleanTitle: 'Apple juice',
        extractedTags: ['apple juice', 'cold pressed'],
      ),
      knownStores: stores,
      dictionaryKeys: keys,
    );
    expect(phrase.type, 'Any');
    expect(phrase.attributeRows, ['cold pressed']);
  });

  test('a cloud tag that names a catalog chain becomes the store', () {
    final updated = applyCloudResult(
      item(tags: const ['gift']),
      const CloudCategoryResult(
        applied: true,
        dictionaryKey: '2% milk',
        category: 'Dairy & Eggs',
        cleanTitle: '2% Milk',
        extractedTags: ['Aldi'],
      ),
      knownStores: const ['Costco'],
    );
    expect(updated.type, 'Aldi');
    expect(updated.attributeRows, ['gift']);
  });

  test('a cloud tag that repeats the product name is dropped', () {
    final updated = applyCloudResult(
      item(
        title: 'Pod Juice Berry Blast Salt Nic',
        tags: const ['55 mg'],
      ),
      const CloudCategoryResult(
        applied: true,
        dictionaryKey: 'pod juice berry blast salt nic',
        category: 'Personal Care & Beauty',
        cleanTitle: 'Pod Juice Berry Blast Salt Nic',
        extractedTags: ['Salt nic', '55 mg'],
      ),
    );
    expect(updated.title, 'Pod Juice Berry Blast Salt Nic');
    expect(updated.attributeRows, ['55 mg']);
    expect(updated.category, 'Personal Care & Beauty');
  });

  test('a cloud aisle change is followed only for the add the shopper is watching', () {
    expect(
      shouldFollowCategoryMove(
        groupedByCategory: true,
        armed: true,
        fromCategory: 'Everything Else',
        toCategory: 'Spices',
      ),
      isTrue,
    );
    expect(
      shouldFollowCategoryMove(
        groupedByCategory: true,
        armed: true,
        fromCategory: 'Everything Else',
        toCategory: 'everything else',
      ),
      isFalse,
    );
    expect(
      shouldFollowCategoryMove(
        groupedByCategory: false,
        armed: true,
        fromCategory: 'Everything Else',
        toCategory: 'Spices',
      ),
      isFalse,
    );
    expect(
      shouldFollowCategoryMove(
        groupedByCategory: true,
        armed: false,
        fromCategory: 'Everything Else',
        toCategory: 'Spices',
      ),
      isFalse,
    );
  });
}
