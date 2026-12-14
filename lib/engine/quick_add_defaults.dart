import 'combined_list.dart';

/// The unit a shopping item gets when the typed name does not include one.
const String unsaidUnit = 'pcs';

/// Units the quick-add default offers. Pieces is the starting choice.
const List<String> quickAddUnits = ['pcs', 'lbs', 'oz', 'gal', 'pk', 'box', 'bag'];

/// A unit written in the name wins. Otherwise the type default is used.
/// An empty default is pieces.
String unitWhenUnsaid(String? spoken, {String fallback = unsaidUnit}) {
  final parsed = spoken?.trim();
  if (parsed != null && parsed.isNotEmpty) return parsed;
  final chosen = fallback.trim();
  return chosen.isEmpty ? unsaidUnit : chosen;
}

/// The list a quick add uses when the typed name does not name one.
/// A saved choice wins while that list still exists. Otherwise the last list
/// this person added to, then the first list.
String? destinationWhenUnsaid({
  required List<String> memberIds,
  String? preferredId,
  String? lastUsedId,
}) {
  if (preferredId != null && memberIds.contains(preferredId)) return preferredId;
  return defaultAddList(memberIds, lastUsedId);
}
