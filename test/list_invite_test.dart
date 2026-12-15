import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/canonical_aisles.dart';
import 'package:listicle_v2/engine/list_invite.dart';
import 'package:listicle_v2/services/list_invite_service.dart';

class _RecordingStore implements InviteStore {
  final List<String> calls = [];
  Object? addError;

  @override
  Future<void> addEditor({
    required String listId,
    required String uid,
    required String displayName,
  }) async {
    calls.add('add:$listId:$uid:$displayName');
    final error = addError;
    if (error != null) throw error;
  }

  @override
  Future<void> deleteInvitation({
    required String uid,
    required String invitationId,
  }) async {
    calls.add('delete:$uid:$invitationId');
  }
}

void main() {
  test('an older invitation and a shopping invitation can join', () {
    expect(invitationCanJoin(null), isTrue);
    expect(invitationCanJoin(''), isTrue);
    expect(invitationCanJoin(shoppingTypeId), isTrue);
  });

  test('an invitation for another type does not join', () {
    expect(invitationCanJoin('sys_movies'), isFalse);
    expect(invitationCanJoin(3), isFalse);
  });

  test('accept adds the editor, then removes the invitation', () async {
    final store = _RecordingStore();
    final result = await ListInviteService(store: store).accept(
      uid: 'guest',
      invitationId: 'invite-1',
      listId: 'list-1',
      typeId: null,
      displayName: 'Rekha',
    );

    expect(result, InviteAcceptResult.joined);
    expect(store.calls, ['add:list-1:guest:Rekha', 'delete:guest:invite-1']);
  });

  test('a failed editor write leaves the invitation in place', () async {
    final store = _RecordingStore()..addError = StateError('denied');
    final service = ListInviteService(store: store);

    await expectLater(
      service.accept(
        uid: 'guest',
        invitationId: 'invite-1',
        listId: 'list-1',
        typeId: shoppingTypeId,
        displayName: 'Rekha',
      ),
      throwsStateError,
    );
    expect(store.calls, ['add:list-1:guest:Rekha']);
  });

  test('a non-shopping invitation is removed without joining', () async {
    final store = _RecordingStore();
    final result = await ListInviteService(store: store).accept(
      uid: 'guest',
      invitationId: 'invite-1',
      listId: 'list-1',
      typeId: 'sys_movies',
      displayName: 'Rekha',
    );

    expect(result, InviteAcceptResult.skipped);
    expect(store.calls, ['delete:guest:invite-1']);
  });
}
