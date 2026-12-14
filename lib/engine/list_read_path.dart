/// Whether the open list should keep its item listener.
///
/// All Shopping has its own listener for every shopping list. The open-list
/// listener stays only while an edit from All Shopping needs that list.
bool keepOpenListListener({
  required bool allShoppingOpen,
  required bool editing,
}) {
  if (!allShoppingOpen) return true;
  return editing;
}

/// A list with no stored count is seeded from the items already on that list.
bool needsStoredCountSeed({required int storedActive, required int storedTotal}) {
  return storedActive < 0 || storedTotal < 0;
}
