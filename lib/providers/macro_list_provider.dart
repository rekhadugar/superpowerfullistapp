import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/canonical_aisles.dart';
import '../engine/combined_list.dart';
import '../engine/list_selection.dart';
import '../engine/reorder_engine.dart';
import '../models/macro_list.dart';
import '../services/account_deletion_service.dart';
import '../services/list_write_report.dart';
import '../services/auth_service.dart';

class MacroListProvider extends ChangeNotifier {
  List<MacroList> _lists = [];
  String? _activeListId;
  String? _combinedTypeId;
  bool _isInitialized = false;
  StreamSubscription? _listSubscription;
  StreamSubscription<User?>? _authSubscription;
  String? _boundUid;

  List<MacroList> get lists => _lists;
  String? get activeListId => _activeListId;
  String? get combinedTypeId => _combinedTypeId;
  bool get isInitialized => _isInitialized;

  MacroList? get activeList {
    try {
      return _lists.firstWhere((l) => l.id == _activeListId);
    } catch (e) {
      return null;
    }
  }

  /// Widget tests seed lists without Firebase.
  @visibleForTesting
  MacroListProvider.seeded({
    required List<MacroList> lists,
    String? activeListId,
    String? combinedTypeId,
    String currentUserId = 'u',
  }) {
    _seeded = true;
    _seededOwnerId = currentUserId;
    _lists = List<MacroList>.of(lists);
    _activeListId = activeListId;
    _combinedTypeId = combinedTypeId;
    _isInitialized = true;
  }

  bool _seeded = false;
  String _seededOwnerId = 'u';

  /// Last type saved by a seeded provider. Production writes do not use this.
  @visibleForTesting
  String? lastCreatedTypeId;

  /// Last name saved by a seeded provider. Production writes do not use this.
  @visibleForTesting
  String? lastCreatedName;

  MacroListProvider() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      final uid = user?.uid;
      if (uid == null) {
        _boundUid = null;
        _listSubscription?.cancel();
        _listSubscription = null;
        _lists = [];
        _activeListId = null;
        _combinedTypeId = null;
        _isInitialized = false;
        notifyListeners();
        return;
      }
      if (_boundUid == uid && _listSubscription != null) return;
      _boundUid = uid;
      _loadLists();
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _listSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadLists() async {
    final uid = AuthService.currentUserId;
    if (uid == null) return;

    await _listSubscription?.cancel();
    final prefs = await SharedPreferences.getInstance();
    _activeListId = prefs.getString('active_list_id');
    _combinedTypeId = prefs.getString('active_combined_type_id');

    _listSubscription = FirebaseFirestore.instance
        .collection('lists')
        .where('editors', arrayContains: uid)
        .snapshots()
        .listen((snapshot) {
      try {
        _lists = snapshot.docs.map((doc) => MacroList.fromMap(doc.data())).toList();
        _lists.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

        final ownedRetired = ownedNonShoppingLists(_lists, uid);
        if (ownedRetired.isNotEmpty) {
          retireOwnedNonShoppingLists();
        } else if (needsStarterShoppingList(_lists)) {
          addList('Groceries', shoppingTypeId);
        }
        final shopping = shoppingListsForSelection(_lists);
        final openId = shoppingOpenListId(lists: _lists, activeListId: _activeListId);
        if (openId != _activeListId) {
          _activeListId = openId;
          if (openId == null) {
            prefs.remove('active_list_id');
          } else {
            prefs.setString('active_list_id', openId);
          }
        }
        if (!shoppingCombinedOpen(_combinedTypeId, shopping.length)) {
          final wasCombined = _combinedTypeId;
          _combinedTypeId = null;
          prefs.remove('active_combined_type_id');
          if (wasCombined == shoppingTypeId && shopping.length == 1) {
            _activeListId = shopping.first.id;
            prefs.setString('active_list_id', _activeListId!);
          }
        }

        _isInitialized = true;
        notifyListeners();
      } catch (error, stack) {
        debugPrint('List snapshot failed: $error\n$stack');
      }
    }, onError: (Object error) {
      debugPrint('List listener failed: $error');
    });
  }

  void setActiveList(String id) async {
    if (!_lists.any((list) => list.id == id && list.typeId == shoppingTypeId)) {
      return;
    }
    _activeListId = id;
    _combinedTypeId = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_list_id', id);
    await prefs.remove('active_combined_type_id');
  }

  void openCombined(String typeId) async {
    if (typeId != shoppingTypeId) return;
    if (!showsCombinedList(shoppingListsForSelection(_lists).length)) return;
    _combinedTypeId = typeId;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_combined_type_id', typeId);
  }

  Future<String?> addList(String name, String typeId) async {
    if (typeId != shoppingTypeId) return null;
    if (_seeded) {
      lastCreatedName = name.trim();
      lastCreatedTypeId = typeId;
      final now = DateTime.now();
      final newList = MacroList(
        id: now.millisecondsSinceEpoch.toString(),
        name: name.trim(),
        typeId: typeId,
        displayOrder: 100,
        createdAt: now,
        updatedAt: now,
        editors: const ['test'],
        ownerId: 'test',
        editorProfiles: const {},
      );
      _lists = [..._lists, newList];
      notifyListeners();
      return newList.id;
    }

    final uid = AuthService.currentUserId;
    if (uid == null) return null;

    // Fetch the current user's name for the profile cache
    final currentUser = FirebaseAuth.instance.currentUser;
    final displayName = currentUser?.displayName ?? 'Creator';

    double maxOrder = 0.0;
    for (var list in _lists) {
      if (list.displayOrder > maxOrder) maxOrder = list.displayOrder;
    }

    final now = DateTime.now();
    final newList = MacroList(
      id: now.millisecondsSinceEpoch.toString(),
      name: name.trim(),
      typeId: typeId,
      displayOrder: maxOrder + 100.0,
      createdAt: now,
      updatedAt: now,
      editors: [uid],
      ownerId: uid,
      editorProfiles: {uid: displayName}, // NEW: Initialize the profile map
    );

    await trackListWrite(FirebaseFirestore.instance
        .collection('lists')
        .doc(newList.id)
        .set(newList.toMap()));
    return newList.id;
  }

  Future<void> leaveList(String id) async {
    if (_seeded) {
      _lists = _lists.where((list) => list.id != id).toList();
      if (_activeListId == id) {
        _activeListId = shoppingOpenListId(lists: _lists, activeListId: _activeListId);
      }
      notifyListeners();
      return;
    }

    final uid = AuthService.currentUserId;
    if (uid == null) return;

    // FIXED: Remove the user from the editors array AND wipe their profile from the cache map
    await trackListWrite(FirebaseFirestore.instance.collection('lists').doc(id).update({
      'editors': FieldValue.arrayRemove([uid]),
      'editorProfiles.$uid': FieldValue.delete(),
      'updatedAt': DateTime.now().toIso8601String(),
    }));

    if (_activeListId == id) {
      _activeListId = _lists.where((l) => l.id != id).isNotEmpty ? _lists.where((l) => l.id != id).first.id : null;
      final prefs = await SharedPreferences.getInstance();
      if (_activeListId != null) {
        await prefs.setString('active_list_id', _activeListId!);
      } else {
        await prefs.remove('active_list_id');
      }
    }
  }

  /// The new owner is already an editor. This person stays an editor until they leave.
  Future<void> passOwnership(String id, String newOwnerId) async {
    final uid = AuthService.currentUserId;
    if (uid == null || newOwnerId == uid) return;

    await trackListWrite(FirebaseFirestore.instance.collection('lists').doc(id).update({
      'ownerId': newOwnerId,
      'updatedAt': DateTime.now().toIso8601String(),
    }));
  }

  /// The owner keeps the list. Everyone else is removed from it.
  Future<void> stopSharing(String id) async {
    if (_seeded) {
      _lists = [
        for (final list in _lists)
          if (list.id == id && list.ownerId == _seededOwnerId)
            list.copyWith(editors: [list.ownerId])
          else
            list,
      ];
      notifyListeners();
      return;
    }

    final uid = AuthService.currentUserId;
    if (uid == null) return;
    final list = _lists.where((entry) => entry.id == id).firstOrNull;
    if (list == null || list.ownerId != uid) return;

    final profiles = <String, Object?>{
      for (final editor in list.editors)
        if (editor != uid) 'editorProfiles.$editor': FieldValue.delete(),
    };
    await trackListWrite(FirebaseFirestore.instance.collection('lists').doc(id).update({
      'editors': [uid],
      ...profiles,
      'updatedAt': DateTime.now().toIso8601String(),
    }));
  }

  Future<void> updateList(String id, String newName) async {
    if (_seeded) {
      final name = newName.trim();
      if (name.isEmpty) return;
      _lists = [
        for (final list in _lists)
          if (list.id == id) list.copyWith(name: name) else list,
      ];
      notifyListeners();
      return;
    }

    final uid = AuthService.currentUserId;
    if (uid == null) return;

    await trackListWrite(FirebaseFirestore.instance
        .collection('lists')
        .doc(id)
        .update({
      'name': newName.trim(),
      'updatedAt': DateTime.now().toIso8601String(),
    }));
  }

  bool _retiringOwnedLists = false;

  /// Deletes non-shopping lists this account owns, with their items, through
  /// [deleteList]. A list this account only edits is left, and it is not opened.
  Future<void> retireOwnedNonShoppingLists() async {
    if (_retiringOwnedLists) return;
    final uid = _seeded ? _seededOwnerId : AuthService.currentUserId;
    if (uid == null) return;
    final ownedRetired = ownedNonShoppingLists(_lists, uid);
    if (ownedRetired.isNotEmpty) {
      _retiringOwnedLists = true;
      try {
        for (final list in ownedRetired) {
          await deleteList(list.id);
        }
      } finally {
        _retiringOwnedLists = false;
      }
    }
    final openId = shoppingOpenListId(lists: _lists, activeListId: _activeListId);
    if (openId != _activeListId) {
      _activeListId = openId;
    }
    if (_seeded && needsStarterShoppingList(_lists)) {
      final createdId = await addList('Groceries', shoppingTypeId);
      _activeListId = createdId;
    }
    notifyListeners();
  }

  Future<void> deleteList(String id) async {
    if (_seeded) {
      final target = _lists.where((list) => list.id == id).firstOrNull;
      if (target == null) return;
      if (target.ownerId != _seededOwnerId) return;
      _lists = _lists.where((list) => list.id != id).toList();
      if (_activeListId == id) {
        _activeListId = shoppingOpenListId(lists: _lists, activeListId: _activeListId);
      }
      notifyListeners();
      return;
    }

    final uid = AuthService.currentUserId;
    if (uid == null) return;

    // Fetch the list to check ownership
    final listDoc = await FirebaseFirestore.instance.collection('lists').doc(id).get();
    if (!listDoc.exists) return;

    final list = MacroList.fromMap(listDoc.data()!);

    // SECURITY: Strictly enforce ownership for deletion
    if (list.ownerId != uid) {
      print("Unauthorized: Only owner can delete this list.");
      return;
    }

    // Item rules read the parent list, so the items go first.
    await AccountDeletionService.deleteQuery(
      FirebaseFirestore.instance.collection('lists').doc(id).collection('items'),
    );
    await trackListWrite(FirebaseFirestore.instance.collection('lists').doc(id).delete());

    if (_activeListId == id) {
      _activeListId = shoppingOpenListId(lists: _lists.where((list) => list.id != id), activeListId: _activeListId);
      final prefs = await SharedPreferences.getInstance();
      if (_activeListId != null) {
        await prefs.setString('active_list_id', _activeListId!);
      } else {
        await prefs.remove('active_list_id');
      }
    }
  }

  /// [newIndex] is the insert index from ReorderableListView.onReorderItem,
  /// counted only among lists of [typeId]. Other types stay in their slots.
  Future<void> reorderListsOfType(String typeId, int oldIndex, int newIndex) async {
    final uid = AuthService.currentUserId;
    if (uid == null) return;

    final next = reorderScoped(_lists, (list) => list.typeId == typeId, oldIndex, newIndex);
    if (identical(next, _lists)) return;

    final batch = FirebaseFirestore.instance.batch();
    final updated = <MacroList>[];
    var writes = 0;
    for (var i = 0; i < next.length; i++) {
      final order = (i + 1) * 100.0;
      final list = next[i].displayOrder == order ? next[i] : next[i].copyWith(displayOrder: order);
      updated.add(list);
      if (list.displayOrder != next[i].displayOrder) {
        writes++;
        batch.update(
          FirebaseFirestore.instance.collection('lists').doc(list.id),
          {
            'displayOrder': order,
            'updatedAt': DateTime.now().toIso8601String(),
          },
        );
      }
    }

    _lists = updated;
    notifyListeners();
    if (writes > 0) await trackListWrite(batch.commit());
  }
}