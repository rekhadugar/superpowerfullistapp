import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mock_global_dictionary.dart';
import '../engine/canonical_aisles.dart';
import '../engine/cloud_result.dart';
import '../engine/dictionary_key.dart';
import '../engine/checkoff_cue.dart';
import '../engine/completion_history.dart';
import '../engine/item_layout_engine.dart';
import '../engine/list_card_facts.dart';
import '../engine/list_read_path.dart';
import '../engine/item_reuse.dart';
import '../engine/item_variant.dart';
import '../engine/pending_items.dart';
import '../engine/quick_add_merge.dart';
import '../services/list_write_report.dart';
import '../engine/reorder_engine.dart';
import '../engine/shopping_resolution.dart';
import '../engine/store_offer.dart';
import '../engine/sort_mode_engine.dart';
import '../engine/sticky_header_engine.dart';
import '../engine/suggestion_ranker.dart';
import '../models/completion_event.dart';
import '../models/list_item.dart';
import '../models/macro_list.dart';
import '../services/active_item_count.dart';
import '../services/item_actor.dart';
import '../services/auth_service.dart';
import '../services/category_override_store.dart';
import '../services/cloud_categorization_service.dart';
import '../services/dictionary_service.dart';

class ListProvider extends ChangeNotifier {
  String? _currentListId;
  double _viewportWidth = 0.0;
  double _textScaleFactor = 1.0;

  String? get currentListId => _currentListId;
  bool get isListeningToItems => _itemsSubscription != null;
  double get viewportWidth => _viewportWidth;
  double get textScaleFactor => _textScaleFactor;

  // --- SORTING STATE & PREFERENCES ---
  SortMode _currentSortMode = SortMode.categories;

  List<String> preferredTypeOrder = [];
  List<String> preferredCategoryOrder = [];

  bool _hasSyncedGlobalDict = false;
  String? _suggestionListKey;
  final List<SmartItem> _globalUserItems = [];
  int _storedActive = -1;
  int _storedTotal = -1;
  List<ListItem> _items = [];
  final Set<String> _pendingItemIds = {};
  StreamSubscription? _itemsSubscription;

  @override
  void dispose() {
    _itemsSubscription?.cancel();
    _stopCheckoffTicker();
    _stopCompactTicker();
    super.dispose();
  }

  // --- GESTURE & SPATIAL CACHE STATE ---
  final ValueNotifier<String?> openSwipeItemId = ValueNotifier(null);

  // ACTIVE LIST CACHE
  final List<dynamic> displayList = [];
  final List<double> cumulativeYOffsets = [];
  double totalListHeight = 0.0;

  // COMPLETED LIST CACHE
  final List<dynamic> checkedDisplayList = [];
  final List<double> checkedCumulativeYOffsets = [];

  // --- SEPARATED INTERACTION STATE ---
  final Set<String> _selectedItemIds = {};
  String? _editItemId;

  Set<String> get selectedItemIds => _selectedItemIds;
  String? get editItemId => _editItemId;

  bool get isBatchModeActive => _selectedItemIds.isNotEmpty;

  void setEditItem(String? id) {
    _editItemId = id;
    if (id != null) {
      _selectedItemIds.clear();
    }
    notifyListeners();
  }

  void toggleSelection(String id) {
    _editItemId = null;
    if (_selectedItemIds.contains(id)) {
      _selectedItemIds.remove(id);
    } else {
      _selectedItemIds.add(id);
    }
    notifyListeners();
  }

  void clearAllInteractions() {
    _selectedItemIds.clear();
    _editItemId = null;
    openSwipeItemId.value = null;
    notifyListeners();
  }

  final Map<String, double> _draftQuantities = {};

  // --- AGILE DICTIONARY STATE ---
  List<String> get activeCategoryDictionary {
    return _getMergedDictionary()
        .map((item) => item.category)
        .where((c) => c.isNotEmpty && c != 'Everything Else')
        .toSet()
        .toList()..sort();
  }

  List<String> get activeStoreDictionary {
    return _getMergedDictionary()
        .map((item) => item.store)
        .where((s) => s.isNotEmpty && s != 'Any')
        .toSet()
        .toList()..sort();
  }

  List<String> get activeTagDictionary {
    return _getMergedDictionary()
        .expand((item) => item.tags)
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()..sort();
  }

  ListProvider() {
    _buildDisplayList();
    _buildCheckedDisplayList();
    runDataMigration();
  }

  /// Drops the open-list item listener. All Shopping uses its own listeners.
  void releaseOpenList() {
    _itemsSubscription?.cancel();
    _itemsSubscription = null;
  }

  /// Counts already stored on the open list. A missing count is seeded from the snapshot.
  void noteStoredCounts({required int active, required int total}) {
    if (active >= 0) _storedActive = active;
    if (total >= 0) _storedTotal = total;
  }

  Future<void> loadItems(String listId) async {
    final uid = AuthService.currentUserId;
    if (uid == null) return;
    if (_currentListId == listId && _itemsSubscription != null) return;
    if (_currentListId != listId) {
      _storedActive = -1;
      _storedTotal = -1;
    }
    _currentListId = listId;
    _itemsSubscription?.cancel();
    _pendingItemIds.clear();

    // FIXED: Now reads from the shared, top-level collection
    _itemsSubscription = FirebaseFirestore.instance
        .collection('lists')
        .doc(listId)
        .collection('items')
        .snapshots()
        .listen((snapshot) {

      final incoming = snapshot.docs.map((doc) => ListItem.fromMap(doc.data())).toList();
      _pendingItemIds.removeWhere((id) => incoming.any((item) => item.id == id));
      final merged = retainPendingItems(
        incoming: incoming,
        local: _items,
        pendingIds: _pendingItemIds,
      );
      final repaired = normalizeItemOrders(merged);
      _items = repaired ?? merged;
      if (repaired != null) _persistOrderRepairs(incoming, repaired);
      final backfilled = itemsWithBackfilledLog(_items);
      final recent = withoutRecentWhileListed(backfilled);
      final changedLogs = completionLogsChanged(_items, recent);
      _items = recent;
      if (changedLogs.isNotEmpty) _persistCompletionLogs(changedLogs);
      _seedOpenListCounts();

      // FIXED: Force the geometry engine to allocate vertical space for tags
      // on all incoming network items before building the UI.
      _recalculateWraps();

      _buildDisplayList();
      _buildCheckedDisplayList();
      notifyListeners();
    }, onError: (Object error) {
      debugPrint('Item listener failed: $error');
    });
  }

  Future<void> _saveItemsToStorage() async {
    if (_currentListId == null) return;
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(_items.map((i) => i.toMap()).toList());
    await prefs.setString('items_$_currentListId', encoded);
  }

  Future<void> _runDailyPurge(SharedPreferences prefs) async {
    final lastPurgeStr = prefs.getString('last_purge_date_$_currentListId');
    final now = DateTime.now();
    bool shouldPurge = false;

    if (lastPurgeStr == null) {
      shouldPurge = true;
    } else {
      final lastPurge = DateTime.parse(lastPurgeStr);
      if (now.difference(lastPurge).inHours >= 24) {
        shouldPurge = true;
      }
    }

    if (shouldPurge) {
      final initialCount = _items.length;
      _items.removeWhere((item) => item.isDeleted);

      if (_items.length < initialCount) {
        final String encoded = jsonEncode(_items.map((i) => i.toMap()).toList());
        await prefs.setString('items_$_currentListId', encoded);
      }

      await prefs.setString('last_purge_date_$_currentListId', now.toIso8601String());
    }
  }

  // --- 1. ISOLATED DATA MIGRATION ---
  void runDataMigration() {
    bool needsMigration = _items.any((item) =>
    item.categoryOrder < 100.0 ||
        item.typeOrder < 100.0 ||
        item.globalCustomOrder < 100.0);

    if (!needsMigration) return;

    _items.sort((a, b) => a.categoryOrder.compareTo(b.categoryOrder));
    for(int i=0; i<_items.length; i++) {
      _items[i] = _items[i].copyWith(categoryOrder: (i+1) * 100.0);
    }

    _items.sort((a, b) => a.typeOrder.compareTo(b.typeOrder));
    for(int i=0; i<_items.length; i++) {
      _items[i] = _items[i].copyWith(typeOrder: (i+1) * 100.0);
    }

    _items.sort((a, b) => a.globalCustomOrder.compareTo(b.globalCustomOrder));
    for(int i=0; i<_items.length; i++) {
      _items[i] = _items[i].copyWith(globalCustomOrder: (i+1) * 100.0);
    }

    _buildDisplayList();
    _buildCheckedDisplayList();
    _saveItemsToStorage();
    notifyListeners();
  }

  void _seedOpenListCounts() {
    final listId = _currentListId;
    if (listId == null) return;
    if (!needsStoredCountSeed(storedActive: _storedActive, storedTotal: _storedTotal)) return;
    final inventory = ListInventory.fromItems(_items);
    ActiveItemCount.seedMissing(
      listId,
      active: inventory.active,
      total: inventory.total,
      storedActive: _storedActive,
      storedTotal: _storedTotal,
    );
    if (_storedActive < 0) _storedActive = inventory.active;
    if (_storedTotal < 0) _storedTotal = inventory.total;
  }

  /// Other lists are read only when quick add or the edit sheet needs their titles.
  Future<void> loadCrossListSuggestions(List<MacroList> lists) async {
    final String? uid;
    try {
      uid = AuthService.currentUserId;
    } catch (_) {
      // The edit sheet can open before Firebase is ready, including in widget tests.
      return;
    }
    if (uid == null) return;
    final ids = lists.map((list) => list.id).toList()..sort();
    final key = ids.join(',');
    if (_hasSyncedGlobalDict && _suggestionListKey == key) return;

    _suggestionListKey = key;
    _hasSyncedGlobalDict = true;
    _globalUserItems.clear();

    for (final list in lists) {
      if (list.id == _currentListId) {
        _rememberSuggestionItems(_items);
        continue;
      }
      final snapshot = await FirebaseFirestore.instance
          .collection('lists')
          .doc(list.id)
          .collection('items')
          .get();
      _rememberSuggestionItems(snapshot.docs.map((doc) => ListItem.fromMap(doc.data())));
    }
    notifyListeners();
  }

  /// All Shopping already holds every shopping item. Use those titles and skip a second read.
  void rememberCrossListSuggestions(Iterable<ListItem> items) {
    _globalUserItems.clear();
    _rememberSuggestionItems(items);
    _hasSyncedGlobalDict = true;
    _suggestionListKey = 'all-shopping';
    notifyListeners();
  }

  void _rememberSuggestionItems(Iterable<ListItem> items) {
    for (final item in items) {
      if (item.isDeleted) continue;
      _globalUserItems.add(SmartItem(
        title: item.title,
        category: item.category,
        store: item.type,
        unit: item.unit,
        tags: item.attributeRows,
      ));
    }
  }

  bool get isEditMode => _selectedItemIds.isNotEmpty;

  double getDraftQuantity(String id) => _draftQuantities[id] ?? 0;

  void updateDraftQuantity(String id, int delta) {
    if (!_draftQuantities.containsKey(id)) return;
    final newQty = _draftQuantities[id]! + delta;
    if (newQty >= 0) {
      _draftQuantities[id] = newQty;
      notifyListeners();
    }
  }

  void clearSelection() {
    _selectedItemIds.clear();
    _draftQuantities.clear();
    _isFullEditRequested = false;
    _isMultiSelectMode = false;
    notifyListeners();
  }

  void commitEdits() {
    if (_currentListId == null) return;
    final uid = AuthService.currentUserId;
    if (uid == null) return;

    final batch = FirebaseFirestore.instance.batch();
    // FIXED: Synced with the shared collection path
    final listRef = FirebaseFirestore.instance
        .collection('lists')
        .doc(_currentListId)
        .collection('items');

    bool changed = false;
    for (String id in _selectedItemIds) {
      final rawIndex = _items.indexWhere((item) => item.id == id);
      if (rawIndex != -1 && _draftQuantities.containsKey(id)) {
        batch.update(listRef.doc(id), withItemActor({'quantity': _draftQuantities[id]!}));
        changed = true;
      }
    }

    if (changed) trackListWrite(batch.commit());
    clearSelection();
  }

  // [newIndex] is the insert index from ReorderableListView.onReorderItem.
  void executeNativeReorder(int oldIndex, int newIndex) {
    final updates = planDisplayReorder(
      displayList: displayList,
      oldIndex: oldIndex,
      newIndex: newIndex,
      mode: _currentSortMode,
    );
    if (updates == null || updates.isEmpty) return;

    for (final update in updates) {
      final rawIndex = _items.indexWhere((item) => item.id == update.id);
      if (rawIndex == -1) continue;
      _items[rawIndex] = _items[rawIndex].copyWith(
        category: update.category,
        type: update.type,
        categoryOrder: update.categoryOrder,
        typeOrder: update.typeOrder,
        globalCustomOrder: update.globalCustomOrder,
      );
    }

    _buildDisplayList();
    notifyListeners();
    _persistItemOrders(updates);
  }

  void _persistItemOrders(List<ItemOrderUpdate> updates) {
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null || updates.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    final items = FirebaseFirestore.instance.collection('lists').doc(_currentListId).collection('items');
    for (final update in updates) {
      batch.update(items.doc(update.id), withItemActor({
        'category': update.category,
        'type': update.type,
        'categoryOrder': update.categoryOrder,
        'typeOrder': update.typeOrder,
        'globalCustomOrder': update.globalCustomOrder,
      }));
    }
    trackListWrite(batch.commit());
  }

  void _persistOrderRepairs(List<ListItem> before, List<ListItem> after) {
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return;

    final previous = {for (final item in before) item.id: item};
    final batch = FirebaseFirestore.instance.batch();
    final items = FirebaseFirestore.instance.collection('lists').doc(_currentListId).collection('items');
    var writes = 0;
    for (final item in after) {
      final prior = previous[item.id];
      if (prior == null) continue;
      if (prior.categoryOrder == item.categoryOrder && prior.typeOrder == item.typeOrder && prior.globalCustomOrder == item.globalCustomOrder) {
        continue;
      }
      batch.update(items.doc(item.id), withItemActor({
        'categoryOrder': item.categoryOrder,
        'typeOrder': item.typeOrder,
        'globalCustomOrder': item.globalCustomOrder,
      }));
      writes++;
    }
    if (writes > 0) trackListWrite(batch.commit());
  }

  /// Copies the shopping list's section order into the display builder.
  /// Does not notify. Call this during build, before reading [displayList].
  void stageGroupOrder(List<String> typeOrder, List<String> categoryOrder) {
    if (_sameOrder(preferredTypeOrder, typeOrder) && _sameOrder(preferredCategoryOrder, categoryOrder)) return;
    preferredTypeOrder = List<String>.from(typeOrder);
    preferredCategoryOrder = List<String>.from(categoryOrder);
    _buildDisplayList();
  }

  bool _sameOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  SortMode get currentSortMode => _currentSortMode;

  List<ListItem> get activeItems {
    return _items.where((item) => !item.isDeleted && !item.isCompleted).toList();
  }

  void applySort(SortMode mode) {
    if (_currentSortMode == mode) return;
    _currentSortMode = mode;
    _buildDisplayList();
  }

  void setSortMode(SortMode newMode) {
    if (_currentSortMode == newMode) return;
    applySort(newMode);
    notifyListeners();
  }

  String? _flashItemId;
  String? get flashItemId => _flashItemId;
  Timer? _flashTimer;
  int _categoryMoveFollow = 0;
  int get categoryMoveFollow => _categoryMoveFollow;
  String? _categoryFollowId;
  DateTime? _categoryFollowUntil;

  double? getOffsetForItem(String id) {
    final index = displayList.indexWhere((element) => element is ListItem && element.id == id);
    if (index != -1 && index < cumulativeYOffsets.length) {
      return cumulativeYOffsets[index];
    }
    return null;
  }

  Future<void> loadItemsForList(String listId) => loadItems(listId);

  ShoppingResolution _resolve({
    required String title,
    required List<String> attributes,
    required String type,
    required String category,
    required double quantity,
    required String unit,
    required String? listTypeId,
    required List<String> storeNames,
    required String fallbackAisle,
    required bool categoryManuallyChosen,
    required bool storeManuallyChosen,
  }) {
    return resolveShoppingInput(
      rawTitle: title,
      tags: attributes,
      store: type,
      category: category,
      quantity: quantity,
      unit: unit,
      shoppingList: listTypeId == shoppingTypeId,
      categoryManuallyChosen: categoryManuallyChosen,
      storeManuallyChosen: storeManuallyChosen,
      knownStores: storeNames,
      fallbackAisle: fallbackAisle,
      overrides: CategoryOverrideStore.instance.current,
      dictionary: DictionaryService.entries,
    );
  }

  String? addItem(
    String title,
    List<String> attributes,
    String type,
    String category,
    double newQty,
    String newUnit, {
    String? listTypeId,
    List<String> storeNames = const [],
    String fallbackAisle = fallbackAisleName,
    bool categoryManuallyChosen = false,
    bool storeManuallyChosen = false,
  }) {
    if (_currentListId == null) return null;
    final uid = AuthService.currentUserId;
    if (uid == null) return null;

    final resolved = _resolve(
      title: title,
      attributes: attributes,
      type: type,
      category: category,
      quantity: newQty,
      unit: newUnit,
      listTypeId: listTypeId,
      storeNames: storeNames,
      fallbackAisle: fallbackAisle,
      categoryManuallyChosen: categoryManuallyChosen,
      storeManuallyChosen: storeManuallyChosen,
    );
    final safeType = resolved.store;
    final safeCategory = resolved.category;
    title = resolved.title;
    attributes = resolved.tags;
    newQty = resolved.quantity;
    newUnit = resolved.unit;
    final sortedNewTags = List<String>.from(attributes)..sort();

    final listRef = FirebaseFirestore.instance
        .collection('lists')
        .doc(_currentListId)
        .collection('items');

    final decision = decideItemReuse(
      items: _items,
      title: title,
      category: safeCategory,
      store: safeType,
      tags: sortedNewTags,
    );
    if (decision.kind == ItemReuseKind.flash && decision.item != null) {
      _flashItem(decision.item!.id);
      return null;
    }
    if (decision.kind == ItemReuseKind.reactivate && decision.item != null) {
      final index = _items.indexWhere((item) => item.id == decision.item!.id);
      if (index != -1) {
        _items[index] = _items[index].copyWith(
          isCompleted: false,
          clearCompletedAt: true,
          completionLog: const [],
        );
        _buildDisplayList();
        _buildCheckedDisplayList();
        _writeHistory(
          _items[index],
          activeDelta: ListCountChange.reopened.active,
          totalDelta: ListCountChange.reopened.total,
        );
        _flashItem(_items[index].id);
      }
      return null;
    }

    double maxCat = 0.0, maxType = 0.0, maxGlobal = 0.0;
    for (var item in _items) {
      if (item.category == safeCategory && item.categoryOrder > maxCat) maxCat = item.categoryOrder;
      if (item.type == safeType && item.typeOrder > maxType) maxType = item.typeOrder;
      if (item.globalCustomOrder > maxGlobal) maxGlobal = item.globalCustomOrder;
    }

    final newItem = ListItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      attributeRows: attributes,
      type: safeType,
      category: safeCategory,
      quantity: newQty,
      unit: newUnit,
      categorizationSource: resolved.categorizationSource,
      categoryOrder: maxCat + 100.0,
      typeOrder: maxType + 100.0,
      globalCustomOrder: maxGlobal + 100.0,
    );

    _items.add(newItem);
    _pendingItemIds.add(newItem.id);
    _buildDisplayList();

    _flashItemId = newItem.id;
    notifyListeners();
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(seconds: 4), () {
      _flashItemId = null;
      notifyListeners();
    });

    if (resolved.overrideKey != null) {
      CategoryOverrideStore.instance.save(resolved.overrideKey!, resolved.category);
    }

    final createdId = newItem.id;
    final createdTitle = title;
    final createdSource = resolved.categorizationSource;
    final createdTypeId = listTypeId;
    final createdListId = _currentListId!;
    ActiveItemCount.commitItem(
      listId: createdListId,
      activeDelta: ListCountChange.created.active,
      totalDelta: ListCountChange.created.total,
      writeItem: (batch) => batch.set(listRef.doc(newItem.id), withItemActor(newItem.toMap())),
    ).then((_) {
      _requestCloudIfMiss(
        listId: createdListId,
        itemId: createdId,
        title: createdTitle,
        source: createdSource,
        listTypeId: createdTypeId,
        storeNames: storeNames,
        dictionaryKeys: DictionaryService.entries.keys.toSet(),
      );
    }).catchError((Object error) {
      debugPrint('addItem failed: $error');
      _pendingItemIds.remove(newItem.id);
      _items.removeWhere((item) => item.id == newItem.id);
      _buildDisplayList();
      notifyListeners();
    });
    return newItem.id;
  }

  /// Moves [offer] onto the item as its store, using the name the shopper confirmed.
  void acceptStoreOffer({
    required String id,
    required StoreOffer offer,
    required String storeName,
  }) {
    if (_currentListId == null) return;
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    final current = _items[index];
    final applied = applyStoreOffer(
      title: current.title,
      tags: current.attributeRows,
      offer: offer,
      confirmedName: storeName,
    );
    var typeOrder = current.typeOrder;
    if (current.type != applied.store) {
      var maxType = 0.0;
      for (final item in _items) {
        if (item.type == applied.store && item.typeOrder > maxType) maxType = item.typeOrder;
      }
      typeOrder = maxType + 100.0;
    }
    _items[index] = current.copyWith(
      title: applied.title,
      attributeRows: applied.tags,
      type: applied.store,
      typeOrder: typeOrder,
    );
    _buildDisplayList();
    notifyListeners();
    trackListWrite(FirebaseFirestore.instance
        .collection('lists')
        .doc(_currentListId)
        .collection('items')
        .doc(id)
        .update(withItemActor({
      'title': applied.title,
      'attributeRows': applied.tags,
      'type': applied.store,
      'typeOrder': typeOrder,
    })));
  }

  void _requestCloudIfMiss({
    required String listId,
    required String itemId,
    required String title,
    required String? source,
    required String? listTypeId,
    required List<String> storeNames,
    required Set<String> dictionaryKeys,
  }) {
    if (listTypeId != shoppingTypeId || source != 'fallback_miss') return;
    _categoryFollowId = itemId;
    _categoryFollowUntil = DateTime.now().add(const Duration(seconds: 8));
    final sentKey = dictionaryKey(title);
    if (sentKey.isEmpty) return;
    unawaited(() async {
      final updated = await CloudCategorizationService.instance.applyIfStillMiss(
        listId: listId,
        itemId: itemId,
        title: title,
        knownStores: storeNames,
        dictionaryKeys: dictionaryKeys,
      );
      if (updated == null || _currentListId != listId) return;
      final index = _items.indexWhere((item) => item.id == itemId);
      if (index == -1) return;
      final current = _items[index];
      if (current.isDeleted || current.categorizationSource != 'fallback_miss') return;
      if (dictionaryKey(current.title) != sentKey) return;
      final follow = shouldFollowCategoryMove(
        groupedByCategory: _currentSortMode == SortMode.categories,
        armed: _categoryFollowArmed(itemId),
        fromCategory: current.category,
        toCategory: updated.category,
      );
      _items[index] = updated;
      _buildDisplayList();
      _buildCheckedDisplayList();
      if (_categoryFollowId == itemId) {
        _categoryFollowId = null;
        _categoryFollowUntil = null;
      }
      if (follow) _presentMovedItem(itemId);
      notifyListeners();
    }());
  }

  bool _categoryFollowArmed(String itemId) {
    final until = _categoryFollowUntil;
    return _categoryFollowId == itemId && until != null && DateTime.now().isBefore(until);
  }

  void _presentMovedItem(String itemId) {
    _flashItemId = itemId;
    _categoryMoveFollow++;
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(seconds: 4), () {
      if (_flashItemId == itemId) {
        _flashItemId = null;
        notifyListeners();
      }
    });
  }

  String toggleCompletion(String id) {
    if (_currentListId == null) return id;
    final uid = AuthService.currentUserId;
    if (uid == null) return id;

    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final wasCompleted = _items[index].isCompleted;
      _items[index] = wasCompleted ? _reopened(_items[index]) : _checkedOff(_items[index], DateTime.now());
      _writeHistory(_items[index], activeDelta: wasCompleted ? 1 : -1);
      _buildDisplayList();
      _buildCheckedDisplayList();
      notifyListeners();
    }
    return id;
  }

  String deleteItem(String id) {
    if (_currentListId == null) return id;
    final uid = AuthService.currentUserId;
    if (uid == null) return id;

    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final item = _items[index];
      final change = ListCountChange.deleted(
        wasActive: !item.isDeleted && !item.isCompleted,
        wasDeleted: item.isDeleted,
      );
      final itemRef = FirebaseFirestore.instance
          .collection('lists')
          .doc(_currentListId)
          .collection('items')
          .doc(id);
      ActiveItemCount.commitItem(
        listId: _currentListId!,
        activeDelta: change.active,
        totalDelta: change.total,
        writeItem: (batch) => batch.update(itemRef, withItemActor({'isDeleted': true})),
      );
    }
    return id;
  }

  void editItem(
    String id,
    String newTitle,
    List<String> newAttributes,
    String type,
    String category,
    double newQty,
    String newUnit, {
    String? listTypeId,
    List<String> storeNames = const [],
    String fallbackAisle = fallbackAisleName,
    bool categoryManuallyChosen = false,
    bool storeManuallyChosen = false,
  }) {
    if (_currentListId == null) return;
    final uid = AuthService.currentUserId;
    if (uid == null) return;

    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final oldItem = _items[index];
      final resolved = _resolve(
        title: newTitle,
        attributes: newAttributes,
        type: type,
        category: category,
        quantity: newQty,
        unit: newUnit,
        listTypeId: listTypeId,
        storeNames: storeNames,
        fallbackAisle: fallbackAisle,
        categoryManuallyChosen: categoryManuallyChosen,
        storeManuallyChosen: storeManuallyChosen,
      );
      newTitle = resolved.title;
      newAttributes = resolved.tags;
      final safeType = resolved.store;
      final safeCategory = resolved.category;
      newQty = resolved.quantity;
      newUnit = resolved.unit;
      if (resolved.overrideKey != null) {
        CategoryOverrideStore.instance.save(resolved.overrideKey!, resolved.category);
      }

      final sortedNewTags = List<String>.from(newAttributes)..sort();
      final newTagString = sortedNewTags.join(",");

      final exactMatchIndex = _items.indexWhere((item) {
        if (item.id == id) return false;
        if (item.isDeleted || item.isCompleted) return false;
        if (item.title.trim().toLowerCase() != newTitle.trim().toLowerCase()) return false;
        if (item.category != safeCategory) return false;
        if (item.type != safeType) return false;
        final itemTags = List<String>.from(item.attributeRows)..sort();
        return itemTags.join(",") == newTagString;
      });

      final batch = FirebaseFirestore.instance.batch();
      // FIXED: Synced with the shared collection path
      final listRef = FirebaseFirestore.instance
          .collection('lists')
          .doc(_currentListId)
          .collection('items');

      if (exactMatchIndex != -1) {
        final existingItem = _items[exactMatchIndex];
        final change = ListCountChange.deleted(
          wasActive: !oldItem.isDeleted && !oldItem.isCompleted,
          wasDeleted: oldItem.isDeleted,
        );
        batch.update(listRef.doc(existingItem.id), withItemActor({
          'quantity': (existingItem.quantity + newQty).clamp(0, 99),
          'unit': newUnit,
        }));
        batch.update(listRef.doc(id), withItemActor({'isDeleted': true}));
        ActiveItemCount.addToBatch(batch, _currentListId!, change.active, totalDelta: change.total);
        trackListWrite(batch.commit());
        triggerSequentialFlash(existingItem.id);
        return;
      }

      double newCatOrder = oldItem.categoryOrder;
      double newTypeOrder = oldItem.typeOrder;

      if (oldItem.category != safeCategory) {
        double maxCat = 0.0;
        for (var i in _items) {
          if (i.category == safeCategory && i.categoryOrder > maxCat) maxCat = i.categoryOrder;
        }
        newCatOrder = maxCat + 100.0;
      }

      if (oldItem.type != safeType) {
        double maxType = 0.0;
        for (var i in _items) {
          if (i.type == safeType && i.typeOrder > maxType) maxType = i.typeOrder;
        }
        newTypeOrder = maxType + 100.0;
      }

      bool wasInactive = oldItem.isDeleted || oldItem.isCompleted;
      final editedListId = _currentListId!;
      final editedTitle = newTitle;
      final editedSource = resolved.categorizationSource;
      final editedTypeId = listTypeId;
      ActiveItemCount.commitItem(
        listId: editedListId,
        activeDelta: wasInactive ? 1 : 0,
        writeItem: (batch) => batch.update(listRef.doc(id), withItemActor({
        'title': newTitle,
        'attributeRows': newAttributes,
        'type': safeType,
        'category': safeCategory,
        'quantity': newQty,
        'unit': newUnit,
        'categorizationSource': resolved.categorizationSource,
        'categoryOrder': newCatOrder,
        'typeOrder': newTypeOrder,
        'isCompleted': false,
        'completedAt': null,
        'completionLog': <Map<String, dynamic>>[],
      })),
      ).then((_) {
        _requestCloudIfMiss(
          listId: editedListId,
          itemId: id,
          title: editedTitle,
          source: editedSource,
          listTypeId: editedTypeId,
          storeNames: storeNames,
          dictionaryKeys: DictionaryService.entries.keys.toSet(),
        );
      }).catchError((Object error) {
        debugPrint('editItem failed: $error');
      });

      clearSelection();
    }
  }

  // --- FLUID SHEET & SELECTION STATE ---
  bool _isFullEditRequested = false;
  bool get isFullEditRequested => _isFullEditRequested;

  bool _isMultiSelectMode = false;
  bool get isMultiSelectMode => _isMultiSelectMode;

  static const Duration compactMotion = Duration(milliseconds: 320);

  bool _compactTarget = false;
  double _compactReveal = 1;
  double _compactFrom = 1;
  bool _compactListMoving = false;
  Timer? _compactTimer;
  DateTime? _compactClock;
  bool _compactTickStarted = false;
  final Map<String, bool> _sectionCompact = {};
  final Map<String, double> _sectionReveal = {};
  final Map<String, double> _sectionFrom = {};
  final Map<String, double> _itemReveal = {};

  /// True once compact view is the chosen end state.
  bool get isCompactView => _compactTarget;

  /// 1 while pills are open, 0 when they are compact. It eases between the two.
  double get compactReveal => _compactReveal;

  /// True when this store or category is compact. A section with no own choice follows the list.
  bool sectionIsCompact(String title) => _sectionCompact[title] ?? _compactTarget;

  /// Pill reveal for one item. Items under a toggled section follow that section.
  double revealForItem(String id) => _itemReveal[id] ?? _compactReveal;

  final CheckoffCue checkoffCue = CheckoffCue();
  final Map<String, void Function()> _commitCheckoff = {};
  final Map<String, void Function()> _undoCommittedCheckoff = {};
  Timer? _checkoffTimer;
  DateTime? _checkoffClock;

  bool isCheckingOff(String id) => checkoffCue.isTinted(id);

  void queueCheckoff(
    List<String> ids, {
    required void Function(String id) commit,
    required void Function(String id) undo,
  }) {
    final added = checkoffCue.queue(ids);
    for (final id in added) {
      _commitCheckoff[id] = () => commit(id);
      _undoCommittedCheckoff[id] = () => undo(id);
    }
    if (added.isEmpty) return;
    if (_checkoffTimer == null) {
      _checkoffClock = DateTime.now();
      _checkoffTimer = Timer.periodic(const Duration(milliseconds: 16), (_) => _advanceCheckoff());
    }
    notifyListeners();
  }

  void cancelCheckoff(List<String> ids) {
    final cancelled = checkoffCue.cancel(ids).toSet();
    for (final id in ids) {
      if (cancelled.contains(id)) {
        _commitCheckoff.remove(id);
        _undoCommittedCheckoff.remove(id);
      } else {
        _commitCheckoff.remove(id);
        _undoCommittedCheckoff.remove(id)?.call();
      }
    }
    _recalculateYOffsets();
    if (checkoffCue.isIdle) _stopCheckoffTicker();
    notifyListeners();
  }

  void _advanceCheckoff() {
    final now = DateTime.now();
    final step = _checkoffClock == null ? const Duration(milliseconds: 16) : now.difference(_checkoffClock!);
    _checkoffClock = now;
    final done = checkoffCue.advance(step);
    for (final id in done) {
      _commitCheckoff.remove(id)?.call();
    }
    _recalculateYOffsets();
    if (checkoffCue.isIdle) _stopCheckoffTicker();
    notifyListeners();
  }

  void _stopCheckoffTicker() {
    _checkoffTimer?.cancel();
    _checkoffTimer = null;
    _checkoffClock = null;
  }

  void _stopCompactTicker() {
    _compactTimer?.cancel();
    _compactTimer = null;
    _compactClock = null;
    _compactTickStarted = false;
  }

  Map<String, double> _checkoffHeightFactors() {
    final id = checkoffCue.collapsingId;
    if (id == null || checkoffCue.collapseScale == 1) return const {};
    return {id: checkoffCue.collapseScale};
  }

  void toggleCompactView() {
    _compactTarget = !_compactTarget;
    _compactFrom = _compactReveal;
    _compactListMoving = true;
    _sectionCompact.clear();
    _sectionReveal.clear();
    _sectionFrom.clear();
    _startCompactTicker();
  }

  /// Collapses or expands only the cards under this store or category header.
  void toggleSectionCompact(String title) {
    final from = _sectionReveal[title] ?? sectionReveal(title);
    final next = !sectionIsCompact(title);
    _sectionCompact[title] = next;
    _sectionFrom[title] = from;
    _sectionReveal[title] = from;
    _startCompactTicker();
  }

  double sectionReveal(String title) {
    if (_sectionReveal.containsKey(title)) return _sectionReveal[title]!;
    if (_sectionCompact.containsKey(title)) return _sectionCompact[title]! ? 0 : 1;
    return _compactReveal;
  }

  void _startCompactTicker() {
    if (_compactTimer != null) {
      _compactFrom = _compactReveal;
      for (final title in _sectionFrom.keys.toList()) {
        _sectionFrom[title] = _sectionReveal[title] ?? _sectionFrom[title]!;
      }
    }
    _compactClock = DateTime.now();
    _compactTickStarted = false;
    _compactTimer ??= Timer.periodic(const Duration(milliseconds: 16), (_) => _advanceCompact());
    _recalculateYOffsets();
    _recalculateCheckedYOffsets();
    notifyListeners();
  }

  void _advanceCompact() {
    if (!_compactTickStarted) {
      _compactTickStarted = true;
      _compactClock = DateTime.now();
    }
    final started = _compactClock;
    if (started == null) return;
    final elapsed = DateTime.now().difference(started).inMilliseconds;
    final t = (elapsed / compactMotion.inMilliseconds).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(t);
    final settled = t >= 1;
    if (_compactListMoving) {
      final destination = _compactTarget ? 0.0 : 1.0;
      _compactReveal = _compactFrom + (destination - _compactFrom) * eased;
      if (settled) {
        _compactReveal = destination;
        _compactFrom = destination;
        _compactListMoving = false;
      }
    }
    for (final title in _sectionFrom.keys.toList()) {
      final sectionDestination = _sectionCompact[title] == true ? 0.0 : 1.0;
      final from = _sectionFrom[title] ?? sectionDestination;
      _sectionReveal[title] = from + (sectionDestination - from) * eased;
      if (settled) _sectionReveal[title] = sectionDestination;
    }
    if (settled) {
      _sectionFrom.clear();
      _stopCompactTicker();
    }
    _recalculateYOffsets();
    _recalculateCheckedYOffsets();
    notifyListeners();
  }

  void setFullEditRequest(bool requested) {
    if (_isFullEditRequested != requested) {
      _isFullEditRequested = requested;
      notifyListeners();
    }
  }

  void toggleMultiSelectMode() {
    _isMultiSelectMode = !_isMultiSelectMode;
    if (!_isMultiSelectMode) {
      clearSelection();
    }
    notifyListeners();
  }

  void selectSingleItem(String id) {
    _selectedItemIds.clear();
    _draftQuantities.clear();
    _selectedItemIds.add(id);

    final item = _items.firstWhere((element) => element.id == id);
    _draftQuantities[id] = item.quantity;

    _isFullEditRequested = false;
    _isMultiSelectMode = false;
    notifyListeners();
  }

  void selectAll(List<String> ids) {
    _selectedItemIds.addAll(ids);
    notifyListeners();
  }

  String _generateVariantKey(String title, String category, String store, List<String> tags) {
    return itemVariantKey(title: title, category: category, store: store, tags: tags);
  }

  List<SmartItem> personalSuggestionItems() => suggestionItemsFromList(_items);

  /// Widget tests seed items without Firebase.
  @visibleForTesting
  void seedItemsForTest(List<ListItem> items) {
    _items = List<ListItem>.of(items);
    _buildDisplayList();
    _buildCheckedDisplayList();
  }

  ListItem? itemById(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return null;
    return _items[index];
  }

  Map<String, dynamic> _historyFields(ListItem item) {
    return withItemActor({
      'isDeleted': item.isDeleted,
      'isCompleted': item.isCompleted,
      'completedAt': item.completedAt?.toIso8601String(),
      'completionLog': item.completionLog.map((event) => event.toMap()).toList(),
    });
  }

  void _writeHistory(ListItem item, {int activeDelta = 0, int totalDelta = 0}) {
    if (_currentListId == null) return;
    final itemRef = FirebaseFirestore.instance
        .collection('lists')
        .doc(_currentListId)
        .collection('items')
        .doc(item.id);
    ActiveItemCount.commitItem(
      listId: _currentListId!,
      activeDelta: activeDelta,
      totalDelta: totalDelta,
      writeItem: (batch) => batch.update(itemRef, _historyFields(item)),
    ).catchError((Object error) {
      debugPrint('item history update failed: $error');
    });
  }

  void _persistCompletionLogs(List<ListItem> items) {
    if (_currentListId == null || items.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    final listRef = FirebaseFirestore.instance.collection('lists').doc(_currentListId).collection('items');
    for (final item in items) {
      batch.update(listRef.doc(item.id), withItemActor({
        'completionLog': item.completionLog.map((event) => event.toMap()).toList(),
      }));
    }
    trackListWrite(batch.commit());
  }

  void _flashItem(String itemId) {
    _flashItemId = itemId;
    notifyListeners();
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(seconds: 4), () {
      if (_flashItemId == itemId) {
        _flashItemId = null;
        notifyListeners();
      }
    });
  }

  ListItem _checkedOff(ListItem item, DateTime now) {
    return item.copyWith(
      isCompleted: true,
      completedAt: now,
      completionLog: [...item.completionLog, completionFromItem(item, now)],
    );
  }

  ListItem _reopened(ListItem item) {
    return item.copyWith(
      isDeleted: false,
      isCompleted: false,
      clearCompletedAt: true,
      completionLog: const [],
    );
  }

  bool isActiveVariant(String title, String category, String store, List<String> tags) {
    final targetKey = _generateVariantKey(title, category, store, tags);
    return _items.any((item) =>
    !item.isDeleted &&
        !item.isCompleted &&
        _generateVariantKey(item.title, item.category, item.type, item.attributeRows) == targetKey
    );
  }

  List<SmartItem> _getMergedDictionary() {
    final Map<String, SmartItem> merged = {};
    final Map<String, int> frequency = {};
    final Map<String, int> recency = {};

    // 1. Mock Global Dictionary (System Defaults)
    for (var item in MockDictionary.globalItems) {
      final key = _generateVariantKey(item.title, item.category, item.store, item.tags);
      merged[key] = item;
      frequency[key] = 0;
      recency[key] = 0;
    }

    int timeIndex = 0;

    // 2. Cross-List Global Items (The new cloud sync!)
    for (var item in _globalUserItems) {
      final key = _generateVariantKey(item.title, item.category, item.store, item.tags);
      merged[key] = item;
      frequency[key] = (frequency[key] ?? 0) + 1;
      recency[key] = timeIndex++;
    }

    // 3. Active List Items (Highest priority/recency)
    for (var item in _items) {
      if (item.isDeleted) continue;

      final key = _generateVariantKey(item.title, item.category, item.type, item.attributeRows);
      merged[key] = SmartItem(
        title: item.title,
        category: item.category,
        store: item.type,
        unit: item.unit,
        tags: item.attributeRows,
      );
      frequency[key] = (frequency[key] ?? 0) + 1;
      recency[key] = timeIndex++;
    }

    final sortedItems = merged.values.toList();
    sortedItems.sort((a, b) {
      final keyA = _generateVariantKey(a.title, a.category, a.store, a.tags);
      final keyB = _generateVariantKey(b.title, b.category, b.store, b.tags);
      final freqA = frequency[keyA] ?? 0;
      final freqB = frequency[keyB] ?? 0;

      if (freqA != freqB) return freqB.compareTo(freqA);

      final recA = recency[keyA] ?? 0;
      final recB = recency[keyB] ?? 0;
      return recB.compareTo(recA);
    });

    return sortedItems;
  }

  List<SmartItem> searchSmartDictionary(String query) {
    final allItems = _getMergedDictionary();

    if (query.trim().isEmpty) {
      return allItems
          .where((item) => !isActiveVariant(item.title, item.category, item.store, item.tags))
          .take(5)
          .toList();
    }

    final q = query.toLowerCase().trim();
    return SuggestionRanker.rank(
      query: q,
      candidates: allItems,
      titleOf: (item) => item.title,
    );
  }

  SmartItem? getMostPopularVariant(String title) {
    final allItems = _getMergedDictionary();
    final q = title.toLowerCase().trim();
    try {
      return allItems.firstWhere((item) => item.title.toLowerCase() == q);
    } catch (e) {
      return null;
    }
  }

  void triggerSequentialFlash(String itemId) {
    Future.delayed(const Duration(milliseconds: 350), () {
      _flashItemId = itemId;
      notifyListeners();

      Future.delayed(const Duration(milliseconds: 1500), () {
        if (_flashItemId == itemId) {
          _flashItemId = null;
          notifyListeners();
        }
      });
    });
  }

  // --- BATCH ACTIONS ---
  List<String> checkAllActiveItems() {
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return [];

    final ids = _items.where((item) => !item.isDeleted && !item.isCompleted).map((item) => item.id).toList();
    queueCheckoff(ids, commit: _commitListCheckoff, undo: _undoListCheckoff);
    return ids;
  }

  List<String> checkSelectedItems() {
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return [];

    final ids = _selectedItemIds.where((id) {
      final index = _items.indexWhere((item) => item.id == id);
      return index != -1 && !_items[index].isCompleted && !_items[index].isDeleted;
    }).toList();
    queueCheckoff(ids, commit: _commitListCheckoff, undo: _undoListCheckoff);
    clearSelection();
    return ids;
  }

  void queueOpenListCheckoff(List<String> ids) {
    queueCheckoff(ids, commit: _commitListCheckoff, undo: _undoListCheckoff);
  }

  void _commitListCheckoff(String id) => toggleCompletion(id);

  void _undoListCheckoff(String id) => restoreItems([id]);

  List<String> deleteSelectedItems() {
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return [];

    final deletedIds = List<String>.from(_selectedItemIds);
    final batch = FirebaseFirestore.instance.batch();
    final listRef = FirebaseFirestore.instance.collection('lists').doc(_currentListId).collection('items');

    var removed = ListCountChange.none;

    for (String id in deletedIds) {
      final index = _items.indexWhere((item) => item.id == id);
      if (index != -1) {
        final item = _items[index];
        removed += ListCountChange.deleted(
          wasActive: !item.isCompleted && !item.isDeleted,
          wasDeleted: item.isDeleted,
        );

        _items[index] = _items[index].copyWith(isDeleted: true);
        batch.update(listRef.doc(id), withItemActor({'isDeleted': true}));
      }
    }

    ActiveItemCount.addToBatch(batch, _currentListId!, removed.active, totalDelta: removed.total);
    trackListWrite(batch.commit());
    clearSelection();
    _buildDisplayList();
    _buildCheckedDisplayList();
    return deletedIds;
  }

  void restoreItems(List<String> ids) {
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return;

    final batch = FirebaseFirestore.instance.batch();
    final listRef = FirebaseFirestore.instance.collection('lists').doc(_currentListId).collection('items');
    var restored = ListCountChange.none;

    for (String id in ids) {
      final index = _items.indexWhere((item) => item.id == id);
      if (index != -1) {
        final item = _items[index];
        restored += ListCountChange.broughtBack(
          wasDeleted: item.isDeleted,
          wasInactive: item.isDeleted || item.isCompleted,
        );

        _items[index] = _items[index].isCompleted
            ? _reopened(_items[index])
            : _items[index].copyWith(isDeleted: false);
        batch.update(listRef.doc(id), _historyFields(_items[index]));
      }
    }
    if (restored.active != 0 || restored.total != 0) {
      ActiveItemCount.addToBatch(batch, _currentListId!, restored.active, totalDelta: restored.total);
      trackListWrite(batch.commit());
      _buildDisplayList();
      _buildCheckedDisplayList();
      notifyListeners();
    }
  }

  Future<void> moveSelectedToTargetList(String targetListId) async {
    if (targetListId == _currentListId || _selectedItemIds.isEmpty) return;
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return;

    final itemsToMove = _items.where((item) => _selectedItemIds.contains(item.id)).toList();
    if (itemsToMove.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    final sourceRef = FirebaseFirestore.instance.collection('lists').doc(_currentListId).collection('items');
    final destRef = FirebaseFirestore.instance.collection('lists').doc(targetListId).collection('items');

    final moved = itemsToMove.fold(
      ListCountChange.none,
      (change, item) => change + ListCountChange.copied(wasDeleted: item.isDeleted, wasCompleted: item.isCompleted),
    );

    _items.removeWhere((item) => _selectedItemIds.contains(item.id));
    _buildDisplayList();
    _buildCheckedDisplayList();

    for (var item in itemsToMove) {
      batch.delete(sourceRef.doc(item.id));
      batch.set(destRef.doc(item.id), withItemActor(item.toMap()));
    }

    ActiveItemCount.addToBatch(batch, _currentListId!, -moved.active, totalDelta: -moved.total);
    ActiveItemCount.addToBatch(batch, targetListId, moved.active, totalDelta: moved.total);

    await trackListWrite(batch.commit());
    clearSelection();
    notifyListeners();
  }

  Future<void> copySelectedToTargetList(String targetListId) async {
    if (targetListId == _currentListId || _selectedItemIds.isEmpty) return;
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return;

    final itemsToCopy = _items.where((item) => _selectedItemIds.contains(item.id)).toList();
    if (itemsToCopy.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    final destRef = FirebaseFirestore.instance.collection('lists').doc(targetListId).collection('items');

    final copied = itemsToCopy.fold(
      ListCountChange.none,
      (change, item) => change + ListCountChange.copied(wasDeleted: item.isDeleted, wasCompleted: item.isCompleted),
    );
    int timeOffset = 0;

    for (var original in itemsToCopy) {
      final newId = DateTime.now().microsecondsSinceEpoch.toString() + original.id + timeOffset.toString();
      final copiedItem = original.copyWith(
        id: newId,
        globalCustomOrder: original.globalCustomOrder + 10.0,
      );

      batch.set(destRef.doc(newId), withItemActor(copiedItem.toMap()));
      timeOffset++;
    }

    ActiveItemCount.addToBatch(batch, targetListId, copied.active, totalDelta: copied.total);

    await trackListWrite(batch.commit());
    clearSelection();
    notifyListeners();
  }

  void copySelectedItems() {
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return;

    final batch = FirebaseFirestore.instance.batch();
    final listRef = FirebaseFirestore.instance.collection('lists').doc(_currentListId).collection('items');
    List<ListItem> newItems = [];

    for (String id in _selectedItemIds) {
      final index = _items.indexWhere((item) => item.id == id);
      if (index != -1) {
        final original = _items[index];
        final copiedItem = original.copyWith(
          id: DateTime.now().microsecondsSinceEpoch.toString() + original.id,
          title: '${original.title} (Copy)',
          globalCustomOrder: original.globalCustomOrder + 10.0,
        );
        newItems.add(copiedItem);
        batch.set(listRef.doc(copiedItem.id), withItemActor(copiedItem.toMap()));
      }
    }

    if (newItems.isNotEmpty) {
      final copied = newItems.fold(
        ListCountChange.none,
        (change, item) => change + ListCountChange.copied(wasDeleted: item.isDeleted, wasCompleted: item.isCompleted),
      );
      ActiveItemCount.addToBatch(batch, _currentListId!, copied.active, totalDelta: copied.total);

      _items.addAll(newItems);
      trackListWrite(batch.commit());
      clearSelection();
      _buildDisplayList();
      _buildCheckedDisplayList();
    }
  }

  void deleteCompletedItems() {
    final uid = AuthService.currentUserId;
    if (uid == null || _currentListId == null) return;

    final batch = FirebaseFirestore.instance.batch();
    final listRef = FirebaseFirestore.instance.collection('lists').doc(_currentListId).collection('items');
    bool changed = false;
    var removed = ListCountChange.none;

    for (int i = 0; i < _items.length; i++) {
      var updated = _items[i];
      var itemChanged = false;
      if (updated.completionLog.isNotEmpty) {
        updated = updated.copyWith(completionLog: const []);
        itemChanged = true;
      }
      if (updated.isCompleted && !updated.isDeleted) {
        removed += ListCountChange.deleted(wasActive: false, wasDeleted: false);
        updated = updated.copyWith(isDeleted: true);
        itemChanged = true;
      }
      if (!itemChanged) continue;
      _items[i] = updated;
      batch.update(listRef.doc(updated.id), _historyFields(updated));
      changed = true;
    }
    if (changed) {
      ActiveItemCount.addToBatch(batch, _currentListId!, removed.active, totalDelta: removed.total);
      trackListWrite(batch.commit());
      _buildDisplayList();
      _buildCheckedDisplayList();
      notifyListeners();
    }
  }

  void updateQuantity(String id, int delta) {
    if (_currentListId == null) return;
    final uid = AuthService.currentUserId;
    if (uid == null) return;

    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final newQuantity = (_items[index].quantity + delta).clamp(0, 99).toDouble();
      if (_items[index].quantity != newQuantity) {
        // FIXED: Synced with the shared collection path
        trackListWrite(FirebaseFirestore.instance
            .collection('lists')
            .doc(_currentListId)
            .collection('items')
            .doc(id)
            .update(withItemActor({'quantity': newQuantity})));
      }
    }
  }

  void updateViewportMetrics(double width, double textScaleFactor) {
    bool changed = false;
    if (_viewportWidth != width && width > 0) {
      _viewportWidth = width;
      changed = true;
    }
    if (_textScaleFactor != textScaleFactor && textScaleFactor > 0) {
      _textScaleFactor = textScaleFactor;
      changed = true;
    }

    if (changed) {
      _recalculateWraps();
      _recalculateYOffsets();
      _recalculateCheckedYOffsets();
      notifyListeners();
    }
  }

  void _recalculateWraps() {
    var stateChanged = false;

    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final metrics = ItemLayoutEngine.measure(
        title: item.title,
        tags: item.attributeRows,
        viewportWidth: _viewportWidth,
        textScale: _textScaleFactor,
      );
      if (metrics == null) return;
      if (item.nWrap != metrics.nWrap || item.nTagRows != metrics.nTagRows) {
        _items[i] = item.copyWith(nWrap: metrics.nWrap, nTagRows: metrics.nTagRows);
        stateChanged = true;
      }
    }

    if (stateChanged || displayList.isEmpty) {
      _buildDisplayList();
      _buildCheckedDisplayList();
      notifyListeners();
    }
  }

  void _buildCheckedDisplayList() {
    checkedDisplayList
      ..clear()
      ..addAll(buildCheckedHistory(items: _items, now: DateTime.now()));
    _recalculateCheckedYOffsets();
  }

  void reactivateFromHistory(String itemId) {
    if (_currentListId == null || AuthService.currentUserId == null) return;
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;
    final item = _items[index];
    if (!item.isCompleted && !item.isDeleted) {
      if (item.completionLog.isNotEmpty) {
        _items[index] = item.copyWith(completionLog: const []);
        _writeHistory(_items[index]);
        _buildCheckedDisplayList();
        notifyListeners();
      }
      _flashItem(item.id);
      return;
    }
    _items[index] = item.copyWith(
      isDeleted: false,
      isCompleted: false,
      clearCompletedAt: true,
      completionLog: const [],
    );
    final change = ListCountChange.broughtBack(
      wasDeleted: item.isDeleted,
      wasInactive: item.isDeleted || item.isCompleted,
    );
    _writeHistory(
      _items[index],
      activeDelta: change.active,
      totalDelta: change.total,
    );
    _buildDisplayList();
    _buildCheckedDisplayList();
    notifyListeners();
    _flashItem(item.id);
  }

  void completeWithoutHistory(
    String itemId, {
    List<CompletionEvent>? log,
    DateTime? completedAt,
  }) {
    if (_currentListId == null || AuthService.currentUserId == null) return;
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;
    final item = _items[index];
    if (item.isCompleted && !item.isDeleted) return;

    final restoredLog = log ?? item.completionLog;
    DateTime? at = completedAt;
    for (final event in restoredLog) {
      if (at == null || event.completedAt.isAfter(at)) at = event.completedAt;
    }
    final wasActive = !item.isDeleted && !item.isCompleted;
    _items[index] = item.copyWith(
      isDeleted: false,
      isCompleted: true,
      completedAt: at ?? DateTime.now(),
      completionLog: restoredLog,
    );
    _writeHistory(
      _items[index],
      activeDelta: wasActive ? -1 : 0,
      totalDelta: item.isDeleted ? 1 : 0,
    );
    _buildDisplayList();
    _buildCheckedDisplayList();
    notifyListeners();
  }

  HistoryLineRemoval? deleteHistoryLine(String eventId) {
    if (_currentListId == null || AuthService.currentUserId == null) return null;
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final eventIndex = item.completionLog.indexWhere((event) => event.id == eventId);
      if (eventIndex == -1) continue;
      final event = item.completionLog[eventIndex];
      final latest = isLatestCompletion(event, item.completionLog);
      final log = [...item.completionLog]..removeAt(eventIndex);
      var updated = item.copyWith(completionLog: log);
      var itemRemoved = false;
      if (latest && item.isCompleted && !item.isDeleted) {
        updated = updated.copyWith(isDeleted: true);
        itemRemoved = true;
      }
      _items[i] = updated;
      _writeHistory(updated);
      _buildDisplayList();
      _buildCheckedDisplayList();
      notifyListeners();
      return HistoryLineRemoval(event, itemRemoved);
    }
    return null;
  }

  void undoDeleteHistoryLine(HistoryLineRemoval removal) {
    if (_currentListId == null || AuthService.currentUserId == null) return;
    final index = _items.indexWhere((item) => item.id == removal.event.itemId);
    if (index == -1) return;
    var updated = _items[index].copyWith(completionLog: [..._items[index].completionLog, removal.event]);
    if (removal.itemRemoved) {
      updated = updated.copyWith(isDeleted: false);
    }
    _items[index] = updated;
    _writeHistory(updated);
    _buildDisplayList();
    _buildCheckedDisplayList();
    notifyListeners();
  }

  void _recalculateCheckedYOffsets() {
    checkedCumulativeYOffsets.clear();
    final calculatedOffsets = StickyHeaderEngine.calculateSpatialCache(
        checkedDisplayList,
        textScaleFactor: _textScaleFactor,
        sortMode: _currentSortMode,
        pillReveal: _compactReveal,
        pillReveals: _pillReveals(checkedDisplayList),
        heightFactors: _checkoffHeightFactors(),
    );
    checkedCumulativeYOffsets.addAll(calculatedOffsets);
  }

  // --- SETTINGS BRIDGE: ORPHAN REASSIGNMENT & SORT SYNC ---
  void syncWithGlobalSettings(List<String> activeStores, List<String> activeCategories) {
    bool itemsChanged = false;

    preferredTypeOrder = activeStores;
    preferredCategoryOrder = activeCategories;

    for (int i = 0; i < _items.length; i++) {
      String newType = _items[i].type;
      String newCategory = _items[i].category;
      bool modified = false;

      if (!activeStores.contains(newType)) {
        newType = 'Any';
        modified = true;
      }
      if (!categorySurvivesSettingsSync(newCategory, activeCategories)) {
        newCategory = fallbackAisleName;
        modified = true;
      }

      if (modified) {
        _items[i] = _items[i].copyWith(type: newType, category: newCategory);
        itemsChanged = true;
      }
    }

    if (itemsChanged) {
      _saveItemsToStorage();
    }

    _buildDisplayList();
    _buildCheckedDisplayList();
    notifyListeners();
  }

  // --- FIXED: BULLETPROOF ACTIVE LIST GROUPING ENGINE ---
  void _buildDisplayList() {
    List<dynamic> strictlySortedArray = [];

    // If grouping by Category or Store, bypass the SortModeEngine and enforce Settings Index exactly
    if (_currentSortMode == SortMode.categories || _currentSortMode == SortMode.types) {

      // 1. Bucket the items
      Map<String, List<ListItem>> groups = {};
      for (var item in activeItems) {
        String key = _currentSortMode == SortMode.categories ? item.category : item.type;
        if (!groups.containsKey(key)) groups[key] = [];
        groups[key]!.add(item);
      }

      // 2. Sort the Group Headers based purely on Global Settings Index
      List<String> sortedKeys = groups.keys.toList();
      List<String> referenceOrder = _currentSortMode == SortMode.categories ? preferredCategoryOrder : preferredTypeOrder;

      sortedKeys.sort((a, b) {
        int indexA = referenceOrder.indexWhere((e) => e.toLowerCase() == a.toLowerCase());
        int indexB = referenceOrder.indexWhere((e) => e.toLowerCase() == b.toLowerCase());

        if (indexA != -1 && indexB != -1) return indexA.compareTo(indexB);
        if (indexA != -1) return -1; // A is recognized, B is an orphan
        if (indexB != -1) return 1;  // B is recognized, A is an orphan
        return a.compareTo(b);       // Both orphans fallback to alphabetical
      });

      // 3. Assemble the final flattened array
      for (String key in sortedKeys) {
        strictlySortedArray.add(key); // Header String
        List<ListItem> currentGroup = groups[key]!;

        // Sort the individual items *inside* the group
        currentGroup.sort((a, b) {
          if (_currentSortMode == SortMode.categories) return a.categoryOrder.compareTo(b.categoryOrder);
          if (_currentSortMode == SortMode.types) return a.typeOrder.compareTo(b.typeOrder);
          return a.globalCustomOrder.compareTo(b.globalCustomOrder);
        });

        strictlySortedArray.addAll(currentGroup);
      }
    } else {
      strictlySortedArray = SortModeEngine.execute(activeItems, _currentSortMode);
    }

    displayList.clear();
    displayList.addAll(strictlySortedArray);
    _recalculateYOffsets();
  }

  Map<String, double> _pillReveals(List<dynamic> list) {
    final reveals = <String, double>{};
    String? section;
    for (final item in list) {
      if (item is String) {
        section = item;
      } else if (item is ListItem) {
        reveals[item.id] = section == null ? _compactReveal : sectionReveal(section);
      } else if (item is CheckedHistoryEntry) {
        reveals[item.item.id] = section == null ? _compactReveal : sectionReveal(section);
      }
    }
    if (identical(list, displayList)) {
      _itemReveal
        ..clear()
        ..addAll(reveals);
    }
    return reveals;
  }

  void _recalculateYOffsets() {
    cumulativeYOffsets.clear();
    final calculatedOffsets = StickyHeaderEngine.calculateSpatialCache(
        displayList,
        textScaleFactor: _textScaleFactor,
        sortMode: _currentSortMode,
        pillReveal: _compactReveal,
        pillReveals: _pillReveals(displayList),
        heightFactors: _checkoffHeightFactors(),
    );
    cumulativeYOffsets.addAll(calculatedOffsets);

    if (cumulativeYOffsets.isNotEmpty) {
      totalListHeight = cumulativeYOffsets.last;
    }
  }

  void syncOpenListItem(String listId, ListItem updatedItem) {
    if (_currentListId != listId) return;
    final index = _items.indexWhere((item) => item.id == updatedItem.id);
    if (index == -1) return;
    _items[index] = updatedItem;
    _buildDisplayList();
    _buildCheckedDisplayList();
    notifyListeners();
  }

  void markOpenListItemPresent(String listId, String itemId) {
    if (_currentListId != listId) return;
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;
    _items[index] = _items[index].copyWith(isDeleted: false);
  }

  void rebuildOpenList() {
    if (_currentListId == null) return;
    _buildDisplayList();
    _buildCheckedDisplayList();
    notifyListeners();
  }
}
