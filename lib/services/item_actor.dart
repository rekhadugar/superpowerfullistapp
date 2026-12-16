import 'auth_service.dart';

/// Marks an item write with the person who made it.
/// A write with no signed-in person is left unchanged.
Map<String, dynamic> withItemActor(Map<String, dynamic> fields) {
  String? uid;
  try {
    uid = AuthService.currentUserId;
  } catch (_) {
    return fields;
  }
  if (uid == null || uid.isEmpty) return fields;
  return {...fields, 'updatedBy': uid};
}
