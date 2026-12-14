import '../models/settings_models.dart';

/// Shopping aisles in section order. `Everything Else` stays last and locked.
const List<String> canonicalAisles = [
  'Produce',
  'Dairy & Eggs',
  'Meat & Seafood',
  'Bakery & Bread',
  'Pantry & Dry Goods',
  'Canned & Jarred',
  'Condiments & Spices',
  'Breakfast & Cereal',
  'Snacks & Sweets',
  'Beverages',
  'Frozen',
  'Deli & Prepared Foods',
  'Baby & Toddler',
  'Household & Cleaning',
  'Personal Care & Beauty',
  'Health & Pharmacy',
  'Pet Supplies',
  'Electronics & Tech',
  'Clothing & Apparel',
  'Hardware & Home Improvement',
  'Home & Kitchen',
  'Everything Else',
];

const String fallbackAisleName = 'Everything Else';
const String shoppingTypeId = 'sys_shopping';

const int dictionaryVersion = 2;

const String dictionaryStoragePath =
    'app_assets/categorization/item_dictionary_v$dictionaryVersion.json.gz';

const String dictionaryManifestPath = 'app_config/categorization_manifest';

bool isCanonicalAisle(String name) {
  final lower = name.trim().toLowerCase();
  return canonicalAisles.any((aisle) => aisle.toLowerCase() == lower);
}

/// A category survives a settings sync when the user still has that aisle,
/// or when it is one of the canonical shopping aisles.
bool categorySurvivesSettingsSync(String category, List<String> activeCategories) {
  final lower = category.trim().toLowerCase();
  if (lower.isEmpty) return false;
  if (activeCategories.any((name) => name.trim().toLowerCase() == lower)) return true;
  return isCanonicalAisle(category);
}

String aisleGroupId(String name) {
  final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  return 'canon_$slug';
}

List<GroupConfig> canonicalShoppingAisles() {
  return [
    for (final name in canonicalAisles)
      GroupConfig(
        id: name == fallbackAisleName ? 'default_c1' : aisleGroupId(name),
        name: name,
        isLocked: name == fallbackAisleName,
      ),
  ];
}

/// Inserts any missing canonical aisles before `Everything Else`.
/// Existing aisles, including a legacy `Dairy`, stay where the user put them.
List<GroupConfig> mergeMissingCanonicalAisles(List<GroupConfig> existing) {
  final names = existing.map((group) => group.name.trim().toLowerCase()).toSet();
  final missing = <GroupConfig>[];
  for (final name in canonicalAisles) {
    if (name == fallbackAisleName) continue;
    if (names.contains(name.toLowerCase())) continue;
    missing.add(GroupConfig(id: aisleGroupId(name), name: name));
  }

  final result = List<GroupConfig>.from(existing);
  final fallbackIndex = result.indexWhere(
    (group) => group.name.trim().toLowerCase() == fallbackAisleName.toLowerCase(),
  );
  if (fallbackIndex == -1) {
    result.addAll(missing);
    result.add(GroupConfig(id: 'default_c1', name: fallbackAisleName, isLocked: true));
    return result;
  }

  result.insertAll(fallbackIndex, missing);
  final fallback = result.lastWhere(
    (group) => group.name.trim().toLowerCase() == fallbackAisleName.toLowerCase(),
  );
  result.removeWhere(
    (group) => group.name.trim().toLowerCase() == fallbackAisleName.toLowerCase(),
  );
  result.add(GroupConfig(
    id: fallback.id,
    name: fallback.name,
    subtitle: fallback.subtitle,
    isLocked: true,
  ));
  return result;
}
