import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'list_write_report.dart';

/// Deletes the signed-in person's private Firestore data.
/// Shared lists are not touched here. The caller leaves or deletes those first.
class AccountDeletionService {
  static Future<void> deletePrivateData(String uid) async {
    final user = FirebaseFirestore.instance.collection('users').doc(uid);
    await _deleteQuery(user.collection('invitations'));
    await _deleteQuery(user.collection('category_overrides'));
    await _deleteQuery(user.collection('push_tokens'));

    final legacyLists = await user.collection('lists').get();
    for (final list in legacyLists.docs) {
      await _deleteQuery(list.reference.collection('items'));
      await list.reference.delete();
    }
    final profile = await user.get();
    if (profile.exists) await user.delete();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('category_overrides_$uid');
    await prefs.remove('active_list_id');
    await prefs.remove('active_combined_type_id');
    await prefs.remove('combined_last_add');
  }

  static Future<void> deleteQuery(Query<Map<String, dynamic>> query) => _deleteQuery(query);

  static Future<void> _deleteQuery(Query<Map<String, dynamic>> query) async {
    final snapshot = await query.get();
    final refs = snapshot.docs.map((doc) => doc.reference).toList();
    const page = 400;
    for (var start = 0; start < refs.length; start += page) {
      final batch = FirebaseFirestore.instance.batch();
      final end = start + page > refs.length ? refs.length : start + page;
      for (final ref in refs.sublist(start, end)) {
        batch.delete(ref);
      }
      await trackListWrite(batch.commit());
    }
  }
}
