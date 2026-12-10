import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../engine/combined_list.dart';
import '../engine/completion_history.dart';
import '../models/list_item.dart';
import '../models/macro_list.dart';
import '../services/active_item_count.dart';

/// Items from every list of one type. A check-off writes back to the item's list.
class CombinedListProvider extends ChangeNotifier {
  String? _typeId;
  final Map<String, String> _names = {};
  final Map<String, List<ListItem>> _byList = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _subs = {};
  final Set<String> _ready = {};

  bool get isReady => _subs.isEmpty || _ready.length == _subs.length;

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
    if (typeId == null) {
      _stop();
      return;
    }

    final members = lists.where((list) => list.typeId == typeId).toList();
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
        _byList[list.id] = snapshot.docs.map((doc) => ListItem.fromMap(doc.data())).toList();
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

    ActiveItemCount.adjust(row.listId, next.isCompleted ? -1 : 1);
    FirebaseFirestore.instance
        .collection('lists')
        .doc(row.listId)
        .collection('items')
        .doc(row.item.id)
        .update({
      'isCompleted': next.isCompleted,
      'isDeleted': next.isDeleted,
      'completedAt': next.completedAt?.toIso8601String(),
      'completionLog': next.completionLog.map((event) => event.toMap()).toList(),
    }).catchError((Object error) {
      debugPrint('Combined check-off failed: $error');
    });
  }

  void _stop() {
    for (final sub in _subs.values) {
      sub.cancel();
    }
    _subs.clear();
    _byList.clear();
    _names.clear();
    _ready.clear();
    _typeId = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
