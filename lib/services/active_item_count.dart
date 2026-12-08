import 'package:cloud_firestore/cloud_firestore.dart';

import 'auth_service.dart';

/// Keeps a list's active-item counter in step with adds, checks, and deletes.
class ActiveItemCount {
  static void adjust(String listId, int delta) {
    if (delta == 0) return;
    if (AuthService.currentUserId == null) return;

    FirebaseFirestore.instance
        .collection('lists')
        .doc(listId)
        .set({'activeItemCount': FieldValue.increment(delta)}, SetOptions(merge: true));
  }
}
