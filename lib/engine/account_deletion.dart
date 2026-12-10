/// What happens to one list when this person deletes their account.
enum AccountListFate {
  /// They are the only person on it. The list is private and is deleted.
  deletePrivate,

  /// Someone else owns it. They leave, and the list stays.
  leave,

  /// They own it and other people still use it. Hand it off, or delete it, first.
  handoff,
}

class AccountListShare {
  final String id;
  final String name;
  final String ownerId;
  final List<String> editors;
  final Map<String, String> editorNames;

  const AccountListShare({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.editors,
    required this.editorNames,
  });

  AccountListShare copyWith({String? ownerId, List<String>? editors}) {
    return AccountListShare(
      id: id,
      name: name,
      ownerId: ownerId ?? this.ownerId,
      editors: editors ?? this.editors,
      editorNames: editorNames,
    );
  }
}

class AccountListDecision {
  final AccountListShare list;
  final AccountListFate fate;

  /// Editors who can become the owner. Empty unless [fate] is [AccountListFate.handoff].
  final List<String> nextOwners;

  const AccountListDecision({
    required this.list,
    required this.fate,
    this.nextOwners = const [],
  });
}

class AccountDeletionPlan {
  final List<AccountListDecision> decisions;

  const AccountDeletionPlan(this.decisions);

  bool get canDelete => decisions.every((decision) => decision.fate != AccountListFate.handoff);

  List<AccountListDecision> get blocked =>
      decisions.where((decision) => decision.fate == AccountListFate.handoff).toList();
}

/// Private lists are deleted. Shared lists they only edit are left behind.
/// A list they own with another editor blocks deletion until that list is handed off or deleted.
AccountDeletionPlan planAccountDeletion({
  required String uid,
  required List<AccountListShare> lists,
}) {
  final decisions = <AccountListDecision>[];
  for (final list in lists) {
    final isOwner = list.ownerId == uid;
    final isEditor = list.editors.contains(uid);
    if (!isOwner && !isEditor) continue;
    if (!isOwner) {
      decisions.add(AccountListDecision(list: list, fate: AccountListFate.leave));
      continue;
    }
    final nextOwners = list.editors.where((id) => id != uid).toList();
    if (nextOwners.isEmpty) {
      decisions.add(AccountListDecision(list: list, fate: AccountListFate.deletePrivate));
    } else {
      decisions.add(AccountListDecision(
        list: list,
        fate: AccountListFate.handoff,
        nextOwners: nextOwners,
      ));
    }
  }
  return AccountDeletionPlan(decisions);
}

const String googleProviderId = 'google.com';

bool googleIsLinked(List<String> providerIds) => providerIds.contains(googleProviderId);

/// Google can be removed only when another sign-in would still open this account.
bool canUnlinkGoogle(List<String> providerIds) =>
    googleIsLinked(providerIds) && providerIds.where((id) => id != googleProviderId).isNotEmpty;

String editorLabel(AccountListShare list, String editorId) {
  final name = list.editorNames[editorId]?.trim() ?? '';
  if (name.isEmpty) return 'Editor';
  return name;
}
