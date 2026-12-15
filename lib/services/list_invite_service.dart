import 'package:cloud_firestore/cloud_firestore.dart';

import '../engine/list_invite.dart';

/// The writes an invitation accept needs. A list read is not one of them.
/// Rules let an editor or the owner read a list. The invited person is neither
/// until the editor write lands.
abstract class InviteStore {
  Future<void> addEditor({
    required String listId,
    required String uid,
    required String displayName,
  });

  Future<void> deleteInvitation({
    required String uid,
    required String invitationId,
  });
}

class FirestoreInviteStore implements InviteStore {
  FirestoreInviteStore({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<void> addEditor({
    required String listId,
    required String uid,
    required String displayName,
  }) {
    return _firestore.collection('lists').doc(listId).update({
      'editors': FieldValue.arrayUnion([uid]),
      'editorProfiles.$uid': displayName,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> deleteInvitation({
    required String uid,
    required String invitationId,
  }) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('invitations')
        .doc(invitationId)
        .delete();
  }
}

enum InviteAcceptResult { joined, skipped, missingList }

/// Joins a shared list, then removes the invitation.
///
/// The invitation stays when the editor write fails, so the person can try again.
class ListInviteService {
  ListInviteService({InviteStore? store}) : _store = store ?? FirestoreInviteStore();

  final InviteStore _store;

  Future<InviteAcceptResult> accept({
    required String uid,
    required String invitationId,
    required String? listId,
    required Object? typeId,
    required String displayName,
  }) async {
    if (!invitationCanJoin(typeId)) {
      await _store.deleteInvitation(uid: uid, invitationId: invitationId);
      return InviteAcceptResult.skipped;
    }
    if (listId == null || listId.isEmpty) {
      return InviteAcceptResult.missingList;
    }
    await _store.addEditor(listId: listId, uid: uid, displayName: displayName);
    await _store.deleteInvitation(uid: uid, invitationId: invitationId);
    return InviteAcceptResult.joined;
  }
}
