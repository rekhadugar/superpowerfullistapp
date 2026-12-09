import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../data/mock_global_dictionary.dart';
import '../engine/canonical_aisles.dart';
import '../engine/suggestion_collapse.dart';
import '../engine/suggestion_ranker.dart';
import 'category_override_store.dart';

class DictionaryService {
  static Map<String, String> entries = {};
  static List<SmartItem> _suggestions = [];
  static bool ready = false;
  static StreamSubscription<User?>? _authSub;

  static void listenForAuth() {
    _authSub ??= FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user == null) {
        entries = {};
        _suggestions = [];
        ready = false;
        await CategoryOverrideStore.instance.stop();
        return;
      }
      await sync();
      await CategoryOverrideStore.instance.start(user.uid);
    });
  }

  /// Loads the cached dictionary, then downloads a newer gzip when the
  /// manifest says so. A missing network or a missing manifest leaves the
  /// cache as it is and never throws.
  static Future<void> sync() async {
    try {
      await _loadLocal();
      final remote = await _readManifest();
      if (remote == null) return;
      final local = await _readLocalManifest();
      final sameVersion = local != null &&
          local.version == remote.version &&
          local.sha256 == remote.sha256 &&
          entries.isNotEmpty;
      if (sameVersion) return;
      await _download(remote);
    } catch (error, stack) {
      debugPrint('Dictionary sync failed: $error\n$stack');
    }
  }

  static List<SmartItem> searchItems(String query) {
    if (!ready || _suggestions.isEmpty) return [];
    final q = query.trim().toLowerCase();
    if (q.length < 3) return [];
    return SuggestionRanker.rank(
      query: q,
      candidates: _suggestions,
      titleOf: (item) => item.title,
      limit: 8,
    );
  }

  static Future<void> _loadLocal() async {
    final file = await _dictionaryFile();
    if (!await file.exists()) return;
    final payload = jsonDecode(await file.readAsString());
    if (payload is! Map) return;
    _applyPayload(Map<String, dynamic>.from(payload));
  }

  static Future<_Manifest?> _readManifest() async {
    final snap = await FirebaseFirestore.instance.doc(dictionaryManifestPath).get();
    if (!snap.exists) return null;
    final data = snap.data();
    if (data == null) return null;
    final version = (data['dictionaryVersion'] as num?)?.toInt();
    final sha = data['sha256']?.toString().trim().toLowerCase();
    final path = data['storagePath']?.toString().trim();
    if (version == null || sha == null || sha.isEmpty || path == null || path.isEmpty) {
      return null;
    }
    return _Manifest(version: version, sha256: sha, storagePath: path);
  }

  static Future<_Manifest?> _readLocalManifest() async {
    final file = await _manifestFile();
    if (!await file.exists()) return null;
    final data = jsonDecode(await file.readAsString());
    if (data is! Map) return null;
    final version = (data['dictionaryVersion'] as num?)?.toInt();
    final sha = data['sha256']?.toString().trim().toLowerCase();
    if (version == null || sha == null || sha.isEmpty) return null;
    return _Manifest(version: version, sha256: sha, storagePath: data['storagePath']?.toString() ?? '');
  }

  static Future<void> _download(_Manifest remote) async {
    final bytes = await FirebaseStorage.instance.ref().child(remote.storagePath).getData(1024 * 1024);
    if (bytes == null || bytes.isEmpty) return;
    final hash = sha256.convert(bytes).toString();
    if (hash != remote.sha256) {
      debugPrint('Dictionary hash mismatch');
      return;
    }
    final decoded = utf8.decode(gzip.decode(bytes));
    final payload = jsonDecode(decoded);
    if (payload is! Map) return;
    final file = await _dictionaryFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(decoded);
    final manifest = await _manifestFile();
    await manifest.writeAsString(jsonEncode({
      'dictionaryVersion': remote.version,
      'sha256': remote.sha256,
      'storagePath': remote.storagePath,
    }));
    _applyPayload(Map<String, dynamic>.from(payload));
  }

  static void _applyPayload(Map<String, dynamic> payload) {
    final raw = payload['entries'];
    if (raw is! Map) return;
    final next = <String, String>{};
    raw.forEach((key, value) {
      final name = key.toString();
      final aisle = value?.toString() ?? '';
      if (name.isNotEmpty && aisle.isNotEmpty) next[name] = aisle;
    });
    entries = next;
    final items = next.entries
        .map((entry) => SmartItem(
              title: entry.key,
              category: entry.value,
              store: 'Any',
              unit: 'pcs',
            ))
        .toList();
    _suggestions = collapseSuggestionsByTitle(items);
    ready = entries.isNotEmpty;
  }

  static Future<File> _dictionaryFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/categorization/dictionary.json');
  }

  static Future<File> _manifestFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/categorization/local_manifest.json');
  }
}

class _Manifest {
  final int version;
  final String sha256;
  final String storagePath;

  const _Manifest({
    required this.version,
    required this.sha256,
    required this.storagePath,
  });
}
