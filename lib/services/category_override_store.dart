import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

/// A snapshot must not drop an aisle that exists only on this device, and an
/// edit that has not been confirmed yet stays ahead of the snapshot.
Map<String, String> mergeOverrideSnapshot({
  required Map<String, String> local,
  required Map<String, String> remote,
  required Map<String, String> pending,
}) {
  return {...local, ...remote, ...pending};
}

/// Per-user `normalized name -> aisle` map. The device copy is used offline.
/// Firestore is `/users/{uid}/category_overrides/{key}`.
class CategoryOverrideStore {
  CategoryOverrideStore._();

  static final CategoryOverrideStore instance = CategoryOverrideStore._();

  Map<String, String> current = {};
  final Map<String, String> _pending = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _uid;

  Future<void> start(String uid) async {
    if (_uid == uid && _sub != null) return;
    await stop();
    _uid = uid;
    await _loadLocal(uid);
    _sub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('category_overrides')
        .snapshots()
        .listen((snapshot) async {
      final remote = <String, String>{};
      for (final doc in snapshot.docs) {
        final category = doc.data()['category']?.toString().trim() ?? '';
        if (doc.id.isEmpty || category.isEmpty) continue;
        remote[doc.id] = category;
      }
      current = mergeOverrideSnapshot(local: current, remote: remote, pending: _pending);
      await _saveLocal(uid);
    }, onError: (Object error) {
      debugPrint('Category overrides unavailable: $error');
    });
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _uid = null;
    current = {};
    _pending.clear();
  }

  Future<void> save(String key, String category) async {
    final cleanKey = key.trim();
    final cleanCategory = category.trim();
    if (cleanKey.isEmpty || cleanCategory.isEmpty || cleanKey.contains('/')) return;
    current[cleanKey] = cleanCategory;
    _pending[cleanKey] = cleanCategory;
    final uid = _uid ?? AuthService.currentUserId;
    if (uid == null) return;
    await _saveLocal(uid);
    FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('category_overrides')
        .doc(cleanKey)
        .set({
      'category': cleanCategory,
      'updatedAt': FieldValue.serverTimestamp(),
    }).then((_) {
      if (_pending[cleanKey] == cleanCategory) _pending.remove(cleanKey);
    }).catchError((Object error) {
      debugPrint('Category override save failed: $error');
    });
  }

  Future<void> _loadLocal(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('category_overrides_$uid');
    if (raw == null) return;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return;
    current = decoded.map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  Future<void> _saveLocal(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('category_overrides_$uid', jsonEncode(current));
  }
}
