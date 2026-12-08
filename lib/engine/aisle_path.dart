/// Resolves the aisle route for one store.
///
/// [savedOrder] is that store's custom route. Categories that no longer exist
/// are dropped. Categories added later are appended in [defaultOrder].
List<String> resolveAislePath({
  required List<String> defaultOrder,
  List<String>? savedOrder,
}) {
  if (savedOrder == null || savedOrder.isEmpty) {
    return List<String>.from(defaultOrder);
  }

  final canonical = <String, String>{
    for (final name in defaultOrder) name.trim().toLowerCase(): name,
  };
  final resolved = <String>[];
  final seen = <String>{};

  for (final name in savedOrder) {
    final key = name.trim().toLowerCase();
    final canon = canonical[key];
    if (canon != null && seen.add(key)) resolved.add(canon);
  }
  for (final name in defaultOrder) {
    if (seen.add(name.trim().toLowerCase())) resolved.add(name);
  }
  return resolved;
}

/// Case-insensitive store key used to store a route.
String aisleStoreKey(String storeName) => storeName.trim().toLowerCase();

int _pathIndex(List<String> path, String name) {
  final key = name.trim().toLowerCase();
  final index = path.indexWhere((entry) => entry.trim().toLowerCase() == key);
  return index == -1 ? 1 << 20 : index;
}

/// Sorts aisle names by a store route. Names missing from the route sink to the bottom.
int compareByAislePath(String a, String b, List<String> path) {
  final byPath = _pathIndex(path, a).compareTo(_pathIndex(path, b));
  if (byPath != 0) return byPath;
  return a.toLowerCase().compareTo(b.toLowerCase());
}

Map<String, List<String>> renameAisleStore(
  Map<String, List<String>> paths,
  String oldName,
  String newName,
) {
  final oldKey = aisleStoreKey(oldName);
  final newKey = aisleStoreKey(newName);
  if (oldKey == newKey || !paths.containsKey(oldKey)) return paths;
  final next = Map<String, List<String>>.from(paths);
  next[newKey] = next.remove(oldKey)!;
  return next;
}

Map<String, List<String>> renameAisleCategory(
  Map<String, List<String>> paths,
  String oldName,
  String newName,
) {
  final oldKey = oldName.trim().toLowerCase();
  final next = <String, List<String>>{};
  for (final entry in paths.entries) {
    next[entry.key] = entry.value
        .map((name) => name.trim().toLowerCase() == oldKey ? newName.trim() : name)
        .toList();
  }
  return next;
}

Map<String, List<String>> removeAisleCategory(
  Map<String, List<String>> paths,
  String name,
) {
  final key = name.trim().toLowerCase();
  final next = <String, List<String>>{};
  for (final entry in paths.entries) {
    next[entry.key] = entry.value.where((item) => item.trim().toLowerCase() != key).toList();
  }
  return next;
}
