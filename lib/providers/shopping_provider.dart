import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../engine/completion_history.dart';
import '../engine/item_layout_engine.dart';
import '../engine/shopping_mode_engine.dart';
import '../models/completion_event.dart';
import '../models/list_item.dart';
import '../models/macro_list.dart';
import '../services/active_item_count.dart';
import '../services/auth_service.dart';
import 'list_provider.dart';

/// One shopping trip. It owns the merged items and writes each change back to
/// the list the item came from. The open list is updated only when that list
/// is the item's origin.
class ShoppingProvider extends ChangeNotifier {
  ShoppingProvider(this._lists);

  ListProvider _lists;

  final List<ListItem> _shoppingModeItems = [];
  final List<ListItem> _shoppingCompletedItems = [];
  final Map<String, String> _itemOriginMap = {};
  String? _activeShoppingStore;
  bool _isLoadingShoppingMode = true;

  List<ListItem> get shoppingModeItems => _shoppingModeItems;
  List<ListItem> get shoppingCompletedItems => _shoppingCompletedItems;
  String? get activeShoppingStore => _activeShoppingStore;
  bool get isLoadingShoppingMode => _isLoadingShoppingMode;

  void attach(ListProvider lists) {
    _lists = lists;
  }

  void setShoppingStore(String? store) {
    _activeShoppingStore = store;
    notifyListeners();
  }

  Future<void> initializeShoppingMode(List<MacroList> allMacroLists) async {
    _isLoadingShoppingMode = true;
    notifyListeners();

    _shoppingModeItems.clear();
    _shoppingCompletedItems.clear();
    _itemOriginMap.clear();
    _activeShoppingStore = null;

    if (AuthService.currentUserId == null) {
      _isLoadingShoppingMode = false;
      notifyListeners();
      return;
    }

    final shoppingLists = allMacroLists.where((list) => list.typeId == 'sys_shopping' && list.activeItemCount != 0).toList();

    final fetchTasks = shoppingLists.map((list) async {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('lists')
            .doc(list.id)
            .collection('items')
            .get();

        return {
          'listId': list.id,
          'listRef': list,
          'docs': snapshot.docs,
        };
      } catch (e) {
        return {'listId': list.id, 'listRef': list, 'docs': <QueryDocumentSnapshot<Map<String, dynamic>>>[]};
      }
    });

    final results = await Future.wait(fetchTasks);

    for (final result in results) {
      final listId = result['listId'] as String;
      final parentList = result['listRef'] as MacroList;
      final docs = result['docs'] as List<dynamic>;

      var actualActiveCount = 0;

      for (final doc in docs) {
        final item = ListItem.fromMap(doc.data());
        if (!item.isDeleted) {
          _itemOriginMap[item.id] = listId;

          if (item.isCompleted) {
            _shoppingCompletedItems.add(item);
          } else {
            actualActiveCount++;
            _shoppingModeItems.add(item);
          }
        }
      }

      if (parentList.activeItemCount == -1) {
        FirebaseFirestore.instance
            .collection('lists')
            .doc(listId)
            .set({'activeItemCount': actualActiveCount}, SetOptions(merge: true));
      }
    }

    _recalculateWraps();
    _isLoadingShoppingMode = false;
    notifyListeners();
  }

  void _recalculateWraps() {
    for (var i = 0; i < _shoppingModeItems.length; i++) {
      _shoppingModeItems[i] = _withMeasuredLayout(_shoppingModeItems[i]);
    }
    for (var i = 0; i < _shoppingCompletedItems.length; i++) {
      _shoppingCompletedItems[i] = _withMeasuredLayout(_shoppingCompletedItems[i]);
    }
  }

  ListItem _withMeasuredLayout(ListItem item) {
    final metrics = ItemLayoutEngine.measure(
      title: item.title,
      tags: item.attributeRows,
      viewportWidth: _lists.viewportWidth,
      textScale: _lists.textScaleFactor,
    );
    if (metrics == null || (item.nWrap == metrics.nWrap && item.nTagRows == metrics.nTagRows)) {
      return item;
    }
    return item.copyWith(nWrap: metrics.nWrap, nTagRows: metrics.nTagRows);
  }

  Future<void> _updateOriginListStorage(String itemId, ListItem updatedItem) async {
    final listId = _itemOriginMap[itemId];
    if (listId == null) return;
    if (AuthService.currentUserId == null) return;

    await FirebaseFirestore.instance
        .collection('lists')
        .doc(listId)
        .collection('items')
        .doc(itemId)
        .update(updatedItem.toMap());

    _lists.syncOpenListItem(listId, updatedItem);
  }

  Future<void> toggleShoppingItemsCompletion(List<String> itemIds) async {
    final listDeltas = <String, int>{};

    for (final itemId in itemIds) {
      final index = _shoppingModeItems.indexWhere((item) => item.id == itemId);
      if (index == -1) continue;

      var item = _shoppingModeItems[index];
      final listId = _itemOriginMap[itemId];
      if (listId != null) {
        listDeltas[listId] = (listDeltas[listId] ?? 0) - 1;
      }

      final checkedAt = DateTime.now();
      item = item.copyWith(
        locations: ShoppingModeEngine.withLearnedStore(item.locations, _activeShoppingStore),
        isCompleted: true,
        completedAt: checkedAt,
        completionLog: [...item.completionLog, completionFromItem(item, checkedAt)],
      );

      _shoppingModeItems.removeAt(index);
      _shoppingCompletedItems.insert(0, item);
      await _updateOriginListStorage(itemId, item);
    }

    for (final entry in listDeltas.entries) {
      ActiveItemCount.adjust(entry.key, entry.value);
    }

    _lists.clearSelection();
    notifyListeners();
  }

  Future<void> restoreShoppingItems(List<String> itemIds) async {
    final listDeltas = <String, int>{};

    for (final itemId in itemIds) {
      final compIndex = _shoppingCompletedItems.indexWhere((item) => item.id == itemId);
      if (compIndex == -1) continue;

      final checked = _shoppingCompletedItems[compIndex];
      final eventId = checked.completedAt == null ? null : completionEventId(checked.id, checked.completedAt!);
      final log = eventId == null
          ? checked.completionLog
          : checked.completionLog.where((event) => event.id != eventId).toList();
      final item = checked.copyWith(isCompleted: false, clearCompletedAt: true, completionLog: log);
      final listId = _itemOriginMap[itemId];
      if (listId != null) {
        listDeltas[listId] = (listDeltas[listId] ?? 0) + 1;
      }

      _shoppingCompletedItems.removeAt(compIndex);
      _shoppingModeItems.insert(0, item);
      await _updateOriginListStorage(itemId, item);
    }

    for (final entry in listDeltas.entries) {
      ActiveItemCount.adjust(entry.key, entry.value);
    }

    notifyListeners();
  }

  Future<void> deleteShoppingItems(List<String> itemIds) async {
    final listDeltas = <String, int>{};

    for (final itemId in itemIds) {
      final index = _shoppingModeItems.indexWhere((item) => item.id == itemId);
      if (index != -1) {
        final item = _shoppingModeItems[index].copyWith(isDeleted: true);
        final listId = _itemOriginMap[itemId];
        if (listId != null) {
          listDeltas[listId] = (listDeltas[listId] ?? 0) - 1;
        }

        _shoppingModeItems.removeAt(index);
        await _updateOriginListStorage(itemId, item);
        continue;
      }

      final compIndex = _shoppingCompletedItems.indexWhere((item) => item.id == itemId);
      if (compIndex != -1) {
        final item = _shoppingCompletedItems[compIndex].copyWith(isDeleted: true);
        _shoppingCompletedItems.removeAt(compIndex);
        await _updateOriginListStorage(itemId, item);
      }
    }

    for (final entry in listDeltas.entries) {
      ActiveItemCount.adjust(entry.key, entry.value);
    }

    _lists.clearSelection();
    notifyListeners();
  }

  Future<void> restoreDeletedShoppingItems(List<String> itemIds) async {
    if (AuthService.currentUserId == null) return;
    final listDeltas = <String, int>{};

    for (final itemId in itemIds) {
      final listId = _itemOriginMap[itemId];
      if (listId == null) continue;

      final docRef = FirebaseFirestore.instance
          .collection('lists')
          .doc(listId)
          .collection('items')
          .doc(itemId);

      final snapshot = await docRef.get();
      if (snapshot.exists && snapshot.data() != null) {
        var item = ListItem.fromMap(snapshot.data()!);
        item = item.copyWith(isDeleted: false);

        await docRef.update({'isDeleted': false});

        if (!item.isCompleted) {
          listDeltas[listId] = (listDeltas[listId] ?? 0) + 1;
          _shoppingModeItems.insert(0, item);
        } else {
          _shoppingCompletedItems.insert(0, item);
        }
      }

      _lists.markOpenListItemPresent(listId, itemId);
    }

    for (final entry in listDeltas.entries) {
      ActiveItemCount.adjust(entry.key, entry.value);
    }

    _lists.rebuildOpenList();
    notifyListeners();
  }

  Future<void> deleteShoppingItemPermanently(String itemId) async {
    final compIndex = _shoppingCompletedItems.indexWhere((item) => item.id == itemId);
    if (compIndex == -1) return;

    final item = _shoppingCompletedItems[compIndex].copyWith(isDeleted: true);
    _shoppingCompletedItems.removeAt(compIndex);
    await _updateOriginListStorage(itemId, item);
    notifyListeners();
  }

  Future<void> banishShoppingItems(List<String> itemIds) async {
    if (_activeShoppingStore == null) return;

    for (final itemId in itemIds) {
      final index = _shoppingModeItems.indexWhere((item) => item.id == itemId);
      if (index == -1) continue;

      var item = _shoppingModeItems[index];
      final currentExclusions = List<String>.from(item.excludedLocations);

      if (!currentExclusions.map((location) => location.toLowerCase()).contains(_activeShoppingStore!.toLowerCase())) {
        currentExclusions.add(_activeShoppingStore!);
        item = item.copyWith(excludedLocations: currentExclusions);

        _shoppingModeItems[index] = item;
        await _updateOriginListStorage(itemId, item);
      }
    }
    _lists.clearSelection();
    notifyListeners();
  }

  Future<void> unbanishShoppingItems(List<String> itemIds) async {
    if (_activeShoppingStore == null) return;

    for (final itemId in itemIds) {
      final index = _shoppingModeItems.indexWhere((item) => item.id == itemId);
      if (index == -1) continue;

      var item = _shoppingModeItems[index];
      final currentExclusions = List<String>.from(item.excludedLocations);
      final storeLower = _activeShoppingStore!.toLowerCase();

      if (currentExclusions.map((location) => location.toLowerCase()).contains(storeLower)) {
        currentExclusions.removeWhere((location) => location.toLowerCase() == storeLower);
        item = item.copyWith(excludedLocations: currentExclusions);

        _shoppingModeItems[index] = item;
        await _updateOriginListStorage(itemId, item);
      }
    }
    _lists.clearSelection();
    notifyListeners();
  }
}
