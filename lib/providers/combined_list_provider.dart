import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/canonical_aisles.dart';
import '../engine/checkoff_cue.dart';
import '../engine/combined_list.dart';
import '../engine/list_selection.dart';
import '../engine/quick_add_defaults.dart';
import '../engine/completion_history.dart';
import '../models/completion_event.dart';
import '../engine/item_reuse.dart';
import '../engine/list_card_facts.dart';
import '../engine/pending_items.dart';
import '../engine/shopping_resolution.dart';
import '../engine/store_offer.dart';
import '../models/list_item.dart';
import '../models/macro_list.dart';
import '../services/active_item_count.dart';
import '../services/item_actor.dart';
import '../services/auth_service.dart';
import '../services/category_override_store.dart';
import '../services/cloud_categorization_service.dart';

/// Items from every shopping list. A check-off writes back to the item's list.
class CombinedListProvider extends ChangeNotifier {
  String? _typeId;
  final Map<String, String> _names = {};
  final Map<String, List<ListItem>> _byList = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _subs = {};
  final Set<String> _ready = {};
  final Map<String, Set<String>> _pending = {};
  final Map<String, String> _lastAdd = {};
  String? _flashKey;
  Timer? _flashTimer;
  final CheckoffCue checkoffCue = CheckoffCue();
  final Set<String> _queuedCheckoffs = {};
  final Set<String> _committedCheckoffs = {};
  Timer? _checkoffTimer;
  DateTime? _checkoffClock;

  CombinedListProvider() {
    _loadLastAdd();
  }

  bool get isReady => _subs.isEmpty || _ready.length == _subs.length;

  /// `listId/itemId` of the row that should flash, or null.
  String? get flashKey => _flashKey;

  /// The list a quick add offers first, in the order of [memberIds].
  /// [preferredId] is the list chosen in settings. It wins while it still exists.
  String? destinationId(List<String> memberIds, {String? preferredId}) {
    return destinationWhenUnsaid(
      memberIds: memberIds,
      preferredId: preferredId,
      lastUsedId: _typeId == null ? null : _lastAdd[_typeId],
    );
  }

  String? lastAddedListId(String typeId) => _lastAdd[typeId];

  List<ListItem> itemsOn(String listId) => List<ListItem>.from(_byList[listId] ?? const []);

  bool isCheckingOff(String listId, String itemId) => checkoffCue.isTinted(_cueKey(listId, itemId));

  double checkoffHeight(String listId, String itemId) => checkoffCue.heightFactor(_cueKey(listId, itemId));

  List<dynamic> recentDisplay(DateTime now) => combinedRecentDisplay(items, now);

  bool get hasRecent => recentDisplay(DateTime.now()).whereType<SourcedHistoryEntry>().isNotEmpty;

  List<SourcedListItem> get items {
    final rows = <SourcedListItem>[];
    for (final entry in _byList.entries) {
      final name = _names[entry.key] ?? '';
      for (final item in entry.value) {
        rows.add(SourcedListItem(item: item, listId: entry.key, listName: name));
      }
    }
    return rows;
  }

  void watch(String? typeId, List<MacroList> lists) {
    if (typeId != shoppingTypeId) {
      _stop();
      return;
    }

    final members = shoppingListsForSelection(lists);
    for (final list in members) {
      _names[list.id] = list.name;
    }

    final ids = members.map((list) => list.id).toSet();
    if (_typeId == typeId && ids.length == _subs.length && ids.every(_subs.containsKey)) {
      return;
    }

    _typeId = typeId;
    final removed = _subs.keys.where((id) => !ids.contains(id)).toList();
    for (final id in removed) {
      _subs.remove(id)?.cancel();
      _byList.remove(id);
      _names.remove(id);
      _ready.remove(id);
    }

    for (final list in members) {
      if (_subs.containsKey(list.id)) continue;
      _subs[list.id] = FirebaseFirestore.instance
          .collection('lists')
          .doc(list.id)
          .collection('items')
          .snapshots()
          .listen((snapshot) {
        final incoming = snapshot.docs.map((doc) => ListItem.fromMap(doc.data())).toList();
        final pending = _pending[list.id] ?? const <String>{};
        _byList[list.id] = retainPendingItems(
          incoming: incoming,
          local: _byList[list.id] ?? const [],
          pendingIds: pending,
        );
        _pending[list.id]?.removeWhere((id) => incoming.any((item) => item.id == id));
        _ready.add(list.id);
        notifyListeners();
      }, onError: (Object error) {
        debugPrint('Combined list listener failed: $error');
      });
    }
  }

  void toggle(SourcedListItem row) {
    final now = DateTime.now();
    final next = row.item.isCompleted
        ? row.item.copyWith(
            isDeleted: false,
            isCompleted: false,
            clearCompletedAt: true,
            completionLog: const [],
          )
        : row.item.copyWith(
            isCompleted: true,
            completedAt: now,
            completionLog: [...row.item.completionLog, completionFromItem(row.item, now)],
          );

    final current = _byList[row.listId];
    if (current != null) {
      final index = current.indexWhere((item) => item.id == row.item.id);
      if (index != -1) current[index] = next;
    }
    notifyListeners();

    final itemRef = FirebaseFirestore.instance
        .collection('lists')
        .doc(row.listId)
        .collection('items')
        .doc(row.item.id);
    ActiveItemCount.commitItem(
      listId: row.listId,
      activeDelta: next.isCompleted ? -1 : 1,
      writeItem: (batch) => batch.update(itemRef, withItemActor({
        'isCompleted': next.isCompleted,
        'isDeleted': next.isDeleted,
        'completedAt': next.completedAt?.toIso8601String(),
        'completionLog': next.completionLog.map((event) => event.toMap()).toList(),
      })),
    ).catchError((Object error) {
      debugPrint('Combined check-off failed: $error');
    });
  }

  void queueCheckoff(SourcedListItem row) {
    if (row.item.isDeleted || row.item.isCompleted) return;
    final key = _cueKey(row.listId, row.item.id);
    final added = checkoffCue.queue([key]);
    if (added.isEmpty) return;
    _queuedCheckoffs.add(key);
    if (_checkoffTimer == null) {
      _checkoffClock = DateTime.now();
      _checkoffTimer = Timer.periodic(const Duration(milliseconds: 16), (_) => _advanceCheckoff());
    }
    notifyListeners();
  }

  void cancelCheckoff(String listId, String itemId) {
    final key = _cueKey(listId, itemId);
    final cancelled = checkoffCue.cancel([key]);
    if (cancelled.isNotEmpty) {
      _queuedCheckoffs.remove(key);
    } else if (_committedCheckoffs.remove(key)) {
      restoreRecent(listId, itemId);
    }
    if (checkoffCue.isIdle) _stopCheckoff();
    notifyListeners();
  }

  void restoreRecent(String listId, String itemId) {
    final row = _row(listId, itemId);
    if (row == null || AuthService.currentUserId == null) return;
    final item = row.item;
    if (!item.isCompleted && !item.isDeleted) {
      if (item.completionLog.isNotEmpty) {
        final cleared = item.copyWith(completionLog: const []);
        _replace(listId, cleared);
        _writeState(listId, cleared);
      }
      _flash(listId, itemId);
      return;
    }
    final next = item.copyWith(
      isDeleted: false,
      isCompleted: false,
      clearCompletedAt: true,
      completionLog: const [],
    );
    _replace(listId, next);
    final change = ListCountChange.broughtBack(
      wasDeleted: item.isDeleted,
      wasInactive: item.isDeleted || item.isCompleted,
    );
    _writeState(listId, next, activeDelta: change.active, totalDelta: change.total);
    _flash(listId, itemId);
  }

  void completeWithoutHistory(
    String listId,
    String itemId, {
    List<CompletionEvent> log = const [],
    DateTime? completedAt,
  }) {
    final row = _row(listId, itemId);
    if (row == null || AuthService.currentUserId == null) return;
    final item = row.item;
    if (item.isCompleted && !item.isDeleted) return;

    DateTime? at = completedAt;
    for (final event in log) {
      if (at == null || event.completedAt.isAfter(at)) at = event.completedAt;
    }
    final wasActive = !item.isDeleted && !item.isCompleted;
    final next = item.copyWith(
      isDeleted: false,
      isCompleted: true,
      completedAt: at ?? DateTime.now(),
      completionLog: log,
    );
    _replace(listId, next);
    _writeState(
      listId,
      next,
      activeDelta: wasActive ? -1 : 0,
      totalDelta: item.isDeleted ? 1 : 0,
    );
  }

  CombinedHistoryRemoval? deleteHistoryLine(String listId, String eventId) {
    if (AuthService.currentUserId == null) return null;
    final current = _byList[listId];
    if (current == null) return null;
    for (var i = 0; i < current.length; i++) {
      final item = current[i];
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
      current[i] = updated;
      notifyListeners();
      _writeState(listId, updated);
      return CombinedHistoryRemoval(listId, HistoryLineRemoval(event, itemRemoved));
    }
    return null;
  }

  void undoDeleteHistoryLine(CombinedHistoryRemoval removal) {
    if (AuthService.currentUserId == null) return;
    final current = _byList[removal.listId];
    if (current == null) return;
    final index = current.indexWhere((item) => item.id == removal.removal.event.itemId);
    if (index == -1) return;
    var updated = current[index].copyWith(
      completionLog: [...current[index].completionLog, removal.removal.event],
    );
    if (removal.removal.itemRemoved) {
      updated = updated.copyWith(isDeleted: false);
    }
    current[index] = updated;
    notifyListeners();
    _writeState(removal.listId, updated);
  }

  void _advanceCheckoff() {
    final now = DateTime.now();
    final step = _checkoffClock == null ? const Duration(milliseconds: 16) : now.difference(_checkoffClock!);
    _checkoffClock = now;
    final done = checkoffCue.advance(step);
    for (final key in done) {
      _queuedCheckoffs.remove(key);
      _committedCheckoffs.add(key);
      _commitQueued(key);
    }
    if (checkoffCue.isIdle) _stopCheckoff();
    notifyListeners();
  }

  void _commitQueued(String key) {
    final split = key.split('/');
    if (split.length != 2) return;
    final row = _row(split[0], split[1]);
    if (row == null || row.item.isCompleted || row.item.isDeleted) return;
    toggle(row);
  }

  void _finishQueuedCheckoffs() {
    final pending = _queuedCheckoffs.toList();
    if (pending.isEmpty) return;
    checkoffCue.cancel(pending);
    _queuedCheckoffs.clear();
    for (final key in pending) {
      _committedCheckoffs.add(key);
      _commitQueued(key);
    }
  }

  SourcedListItem? _row(String listId, String itemId) {
    final current = _byList[listId];
    if (current == null) return null;
    final index = current.indexWhere((item) => item.id == itemId);
    if (index == -1) return null;
    return SourcedListItem(item: current[index], listId: listId, listName: _names[listId] ?? '');
  }

  void _writeState(
    String listId,
    ListItem item, {
    int activeDelta = 0,
    int totalDelta = 0,
  }) {
    _update(
      listId,
      item.id,
      {
        'isCompleted': item.isCompleted,
        'isDeleted': item.isDeleted,
        'completedAt': item.completedAt?.toIso8601String(),
        'completionLog': item.completionLog.map((event) => event.toMap()).toList(),
      },
      activeDelta: activeDelta,
      totalDelta: totalDelta,
    );
  }

  String _cueKey(String listId, String itemId) => '$listId/$itemId';

  void _stopCheckoff() {
    _checkoffTimer?.cancel();
    _checkoffTimer = null;
    _checkoffClock = null;
  }

  String? addItem({
    required String listId,
    required String title,
    List<String> tags = const [],
    String store = 'Any',
    String category = fallbackAisleName,
    double quantity = 0,
    String unit = 'pcs',
    List<String> storeNames = const [],
    String fallbackAisle = fallbackAisleName,
    bool categoryManuallyChosen = false,
    bool storeManuallyChosen = false,
    Map<String, String> overrides = const {},
    Map<String, String> dictionary = const {},
  }) {
    final typeId = _typeId;
    if (typeId == null || typeId != shoppingTypeId || AuthService.currentUserId == null) return null;

    final resolved = resolveShoppingInput(
      rawTitle: title,
      tags: tags,
      store: store,
      category: category,
      quantity: quantity,
      unit: unit,
      shoppingList: true,
      categoryManuallyChosen: categoryManuallyChosen,
      storeManuallyChosen: storeManuallyChosen,
      knownStores: storeNames,
      fallbackAisle: fallbackAisle,
      overrides: overrides,
      dictionary: dictionary,
    );
    final plan = planCombinedAdd(
      existing: itemsOn(listId),
      newId: DateTime.now().millisecondsSinceEpoch.toString(),
      title: resolved.title,
      category: resolved.category,
      store: resolved.store,
      tags: resolved.tags,
      quantity: resolved.quantity,
      unit: resolved.unit,
      categorizationSource: resolved.categorizationSource,
    );

    _lastAdd[typeId] = listId;
    _persistLastAdd();
    if (resolved.overrideKey != null) {
      CategoryOverrideStore.instance.save(resolved.overrideKey!, resolved.category);
    }

    final item = plan.item;
    if (plan.kind == ItemReuseKind.flash) {
      _flash(listId, item.id);
      return null;
    }
    if (plan.kind == ItemReuseKind.reactivate) {
      _replace(listId, item);
      _update(
        listId,
        item.id,
        {
          'isCompleted': false,
          'isDeleted': false,
          'completedAt': null,
          'completionLog': <Map<String, dynamic>>[],
        },
        activeDelta: ListCountChange.reopened.active,
        totalDelta: ListCountChange.reopened.total,
      );
      _flash(listId, item.id);
      return null;
    }

    _replace(listId, item);
    _pending.putIfAbsent(listId, () => {}).add(item.id);
    _flash(listId, item.id);

    final itemRef = FirebaseFirestore.instance
        .collection('lists')
        .doc(listId)
        .collection('items')
        .doc(item.id);
    ActiveItemCount.commitItem(
      listId: listId,
      activeDelta: ListCountChange.created.active,
      totalDelta: ListCountChange.created.total,
      writeItem: (batch) => batch.set(itemRef, withItemActor(item.toMap())),
    )
        .then((_) {
      if (resolved.categorizationSource != 'fallback_miss') return;
      CloudCategorizationService.instance.applyIfStillMiss(
        listId: listId,
        itemId: item.id,
        title: item.title,
        knownStores: storeNames,
        dictionaryKeys: dictionary.keys.toSet(),
      ).then((updated) {
        if (updated != null) _flash(listId, item.id);
      });
    }).catchError((Object error) {
      debugPrint('Combined add failed: $error');
      _pending[listId]?.remove(item.id);
      _byList[listId]?.removeWhere((row) => row.id == item.id);
      notifyListeners();
    });
    return item.id;
  }

  /// Moves [offer] onto the item as its store, using the name the shopper confirmed.
  void acceptStoreOffer({
    required String listId,
    required String itemId,
    required StoreOffer offer,
    required String storeName,
  }) {
    final current = _byList[listId];
    if (current == null) return;
    final index = current.indexWhere((item) => item.id == itemId);
    if (index == -1) return;
    final item = current[index];
    final applied = applyStoreOffer(
      title: item.title,
      tags: item.attributeRows,
      offer: offer,
      confirmedName: storeName,
    );
    var typeOrder = item.typeOrder;
    if (item.type != applied.store) {
      var maxType = 0.0;
      for (final row in current) {
        if (row.type == applied.store && row.typeOrder > maxType) maxType = row.typeOrder;
      }
      typeOrder = maxType + 100.0;
    }
    current[index] = item.copyWith(
      title: applied.title,
      attributeRows: applied.tags,
      type: applied.store,
      typeOrder: typeOrder,
    );
    notifyListeners();
    _update(listId, itemId, {
      'title': applied.title,
      'attributeRows': applied.tags,
      'type': applied.store,
      'typeOrder': typeOrder,
    });
  }

  void deleteItem(SourcedListItem row) {
    if (row.item.isDeleted) return;
    final next = row.item.copyWith(isDeleted: true);
    _replace(row.listId, next);
    final change = ListCountChange.deleted(
      wasActive: !row.item.isCompleted,
      wasDeleted: false,
    );
    _update(
      row.listId,
      row.item.id,
      {'isDeleted': true},
      activeDelta: change.active,
      totalDelta: change.total,
    );
  }

  void restoreDeleted(String listId, String itemId) {
    final current = _byList[listId];
    if (current == null) return;
    final index = current.indexWhere((item) => item.id == itemId);
    if (index == -1 || !current[index].isDeleted) return;
    final next = current[index].copyWith(isDeleted: false);
    current[index] = next;
    final change = ListCountChange.broughtBack(wasDeleted: true, wasInactive: true);
    notifyListeners();
    _update(
      listId,
      itemId,
      {'isDeleted': false},
      activeDelta: change.active,
      totalDelta: change.total,
    );
  }

  void _replace(String listId, ListItem next) {
    final current = _byList.putIfAbsent(listId, () => []);
    final index = current.indexWhere((item) => item.id == next.id);
    if (index == -1) {
      current.add(next);
    } else {
      current[index] = next;
    }
    notifyListeners();
  }

  void _update(
    String listId,
    String itemId,
    Map<String, dynamic> fields, {
    int activeDelta = 0,
    int totalDelta = 0,
  }) {
    final itemRef = FirebaseFirestore.instance
        .collection('lists')
        .doc(listId)
        .collection('items')
        .doc(itemId);
    ActiveItemCount.commitItem(
      listId: listId,
      activeDelta: activeDelta,
      totalDelta: totalDelta,
      writeItem: (batch) => batch.update(itemRef, withItemActor(fields)),
    ).catchError((Object error) {
      debugPrint('Combined item update failed: $error');
    });
  }

  void _flash(String listId, String itemId) {
    _flashKey = '$listId/$itemId';
    notifyListeners();
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(seconds: 4), () {
      _flashKey = null;
      notifyListeners();
    });
  }

  Future<void> _loadLastAdd() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('combined_last_add');
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      decoded.forEach((key, value) {
        if (value is String) _lastAdd[key.toString()] = value;
      });
      notifyListeners();
    } catch (error) {
      debugPrint('Combined last-add load failed: $error');
    }
  }

  Future<void> _persistLastAdd() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('combined_last_add', jsonEncode(_lastAdd));
    } catch (error) {
      debugPrint('Combined last-add save failed: $error');
    }
  }

  void _stop() {
    for (final sub in _subs.values) {
      sub.cancel();
    }
    _subs.clear();
    _finishQueuedCheckoffs();
    _byList.clear();
    _names.clear();
    _ready.clear();
    _pending.clear();
    _typeId = null;
    _flashTimer?.cancel();
    _flashKey = null;
    _stopCheckoff();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
