import 'canonical_aisles.dart';

/// Whether accepting this invitation should add the person to the list.
///
/// A missing type is an older invitation. This app sends shopping shares, and
/// an older invitation still joins. A type that is present and is not shopping
/// does not join.
bool invitationCanJoin(Object? typeId) {
  if (typeId == null) return true;
  if (typeId is! String) return false;
  final trimmed = typeId.trim();
  if (trimmed.isEmpty) return true;
  return trimmed == shoppingTypeId;
}
