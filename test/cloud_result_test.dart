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
}
