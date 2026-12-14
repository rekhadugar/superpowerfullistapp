import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../engine/canonical_aisles.dart';
import '../engine/cloud_result.dart';
import '../models/list_item.dart';

/// Asks the shopping callable for a miss, then writes the item only if it is
/// still the same miss. The function is not required for adding an item.
class CloudCategorizationService {
  CloudCategorizationService._();

  static final CloudCategorizationService instance = CloudCategorizationService._();

  Future<ListItem?> applyIfStillMiss({
    required String listId,
    required String itemId,
    required String title,
    List<String> knownStores = const [],
    Set<String> dictionaryKeys = const {},
  }) async {
    try {
      final result = await _categorize(title);
      if (result == null || !result.applied) return null;
      final doc = FirebaseFirestore.instance
          .collection('lists')
          .doc(listId)
          .collection('items')
          .doc(itemId);
      return await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(doc);
        if (!snap.exists || snap.data() == null) return null;
        final item = ListItem.fromMap(snap.data()!);
        if (!shouldApplyCloudResult(
          itemExists: true,
          isDeleted: item.isDeleted,
          categorizationSource: item.categorizationSource,
          currentTitle: item.title,
          result: result,
        )) {
          return null;
        }
        final updated = applyCloudResult(
          item,
          result,
          knownStores: knownStores,
          dictionaryKeys: dictionaryKeys,
        );
        tx.update(doc, {
          'title': updated.title,
          'type': updated.type,
          'attributeRows': updated.attributeRows,
          'category': updated.category,
          'categorizationSource': updated.categorizationSource,
        });
        return updated;
      });
    } catch (error, stack) {
      debugPrint('Cloud categorization skipped: $error\n$stack');
      return null;
    }
  }

  Future<CloudCategoryResult?> _categorize(String title) async {
    final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('categorizeShoppingItem');
    final response = await callable.call({
      'title': title,
      'typeId': shoppingTypeId,
    });
    final data = Map<String, dynamic>.from(response.data as Map);
    final tags = data['extractedTags'];
    return CloudCategoryResult(
      applied: data['applied'] == true,
      dictionaryKey: data['dictionaryKey']?.toString() ?? '',
      category: data['category']?.toString(),
      cleanTitle: data['cleanTitle']?.toString(),
      extractedTags: tags is List ? tags.map((tag) => tag.toString()).toList() : const [],
    );
  }
}
