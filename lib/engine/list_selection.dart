import '../models/macro_list.dart';
import 'canonical_aisles.dart';
import 'combined_list.dart';

/// Shopping lists on the Lists page, in their saved order.
List<MacroList> shoppingListsForSelection(Iterable<MacroList> lists) {
  final shopping = lists.where((list) => list.typeId == shoppingTypeId).toList()
    ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
  return shopping;
}

/// First launch, or an account that has only other types, still needs Groceries.
bool needsStarterShoppingList(Iterable<MacroList> lists) =>
    shoppingListsForSelection(lists).isEmpty;

/// The shopping list to open. A saved shopping list stays open. A saved list of
/// another type is left unopened, and the first shopping list is used instead.
String? shoppingOpenListId({
  required Iterable<MacroList> lists,
  String? activeListId,
}) {
  final shopping = shoppingListsForSelection(lists);
  if (shopping.isEmpty) return null;
  if (activeListId != null && shopping.any((list) => list.id == activeListId)) {
    return activeListId;
  }
  return shopping.first.id;
}

/// All Shopping stays open only for shopping, and only when there are two lists.
bool shoppingCombinedOpen(String? combinedTypeId, int shoppingCount) =>
    combinedTypeId == shoppingTypeId && showsCombinedList(shoppingCount);

/// Non-shopping lists this account owns. A list this account only edits is left.
List<MacroList> ownedNonShoppingLists(Iterable<MacroList> lists, String ownerId) {
  return lists
      .where((list) => list.typeId != shoppingTypeId && list.ownerId == ownerId)
      .toList();
}
