import 'package:cloud_firestore/cloud_firestore.dart';

import 'auth_service.dart';
import 'list_write_report.dart';

/// Keeps a list's active-item counter in step with adds, checks, and deletes.
class ActiveItemCount {
  static void adjust(String listId, int delta, {int totalDelta = 0}) {
    if (delta == 0 && totalDelta == 0) return;
    if (AuthService.currentUserId == null) return;

    final data = <String, dynamic>{};
    if (delta != 0) data['activeItemCount'] = FieldValue.increment(delta);
    if (totalDelta != 0) data['totalItemCount'] = FieldValue.increment(totalDelta);

    trackListWrite(FirebaseFirestore.instance
        .collection('lists')
        .doc(listId)
        .set(data, SetOptions(merge: true)));
  }

  /// Fills a count that has never been stored. A later item change uses [adjust].
  static void seedMissing(
    String listId, {
    required int active,
    required int total,
    required int storedActive,
    required int storedTotal,
  }) {
    if (AuthService.currentUserId == null) return;
    final data = <String, dynamic>{};
    if (storedActive < 0) data['activeItemCount'] = active;
    if (storedTotal < 0) data['totalItemCount'] = total;
    if (data.isEmpty) return;

    trackListWrite(FirebaseFirestore.instance.collection('lists').doc(listId).set(data, SetOptions(merge: true)));
  }
}
