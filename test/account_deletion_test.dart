import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/account_deletion.dart';

AccountListShare _list({
  required String id,
  required String ownerId,
  List<String> editors = const [],
  Map<String, String> names = const {},
  String name = 'Groceries',
}) {
  return AccountListShare(
    id: id,
    name: name,
    ownerId: ownerId,
    editors: editors,
    editorNames: names,
  );
}

void main() {
  test('a private list is deleted and a shared list is left behind', () {
    final plan = planAccountDeletion(
      uid: 'me',
      lists: [
        _list(id: 'private', ownerId: 'me', editors: const ['me']),
        _list(id: 'shared', ownerId: 'ada', editors: const ['ada', 'me'], name: 'Party'),
        _list(id: 'stranger', ownerId: 'ada', editors: const ['ada']),
      ],
    );

    expect(plan.canDelete, isTrue);
    expect(plan.blocked, isEmpty);
    expect(plan.decisions.map((decision) => decision.fate), [
      AccountListFate.deletePrivate,
      AccountListFate.leave,
    ]);
    expect(plan.decisions.map((decision) => decision.list.id), ['private', 'shared']);
  });

  test('owning a list other people use blocks account deletion', () {
    final plan = planAccountDeletion(
      uid: 'me',
      lists: [
        _list(
          id: 'party',
          ownerId: 'me',
          editors: const ['me', 'ada'],
          names: const {'ada': 'Ada'},
          name: 'Party',
        ),
      ],
    );

    expect(plan.canDelete, isFalse);
    expect(plan.blocked, hasLength(1));
    expect(plan.blocked.single.nextOwners, ['ada']);
    expect(editorLabel(plan.blocked.single.list, 'ada'), 'Ada');
    expect(editorLabel(plan.blocked.single.list, 'missing'), 'Editor');
  });

  test('google stays linked when it is the only sign-in', () {
    expect(googleIsLinked(const []), isFalse);
    expect(googleIsLinked(const ['google.com']), isTrue);
    expect(canUnlinkGoogle(const ['google.com']), isFalse);
    expect(canUnlinkGoogle(const ['google.com', 'password']), isTrue);
    expect(canUnlinkGoogle(const ['password']), isFalse);
  });
}
