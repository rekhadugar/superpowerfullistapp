import 'package:flutter/material.dart';

import '../engine/sort_mode_engine.dart';
import '../models/list_item.dart';
import '../providers/list_provider.dart';
import '../providers/shopping_provider.dart';
import '../theme/app_theme.dart';
import 'action_toast.dart';
import 'list_item_card.dart';
import 'swipe_action_wrapper.dart';

/// One item on a shopping trip. Hide and check write through [trip].
class ShoppingItemTile extends StatelessWidget {
  final ListItem item;
  final String activeStore;
  final ShoppingProvider trip;
  final ListProvider lists;
  final bool isHidden;

  const ShoppingItemTile({
    super.key,
    required this.item,
    required this.activeStore,
    required this.trip,
    required this.lists,
    this.isHidden = false,
  });

  @override
  Widget build(BuildContext context) {
    final isBatchMode = lists.selectedItemIds.isNotEmpty;

    return SwipeActionWrapper(
      itemId: item.id,
      requireConfirm: true,
      isBatchModeActive: isBatchMode,
      menuColor: isHidden ? AppColors.primaryAction : Colors.orange,
      menuIcon: isHidden ? Icons.visibility : Icons.visibility_off,
      menuLabel: isHidden ? 'Tap To Unhide' : 'Tap To Hide',
      onCheckout: () => _checkOff(context),
      onEdit: () {
        lists.clearAllInteractions();
        lists.setEditItem(item.id);
        lists.setFullEditRequest(true);
      },
      onDelete: () {
        if (isHidden) {
          trip.unbanishShoppingItems([item.id]);
          ActionToast.show(context, '${item.title} restored to $activeStore', () => trip.banishShoppingItems([item.id]));
        } else {
          trip.banishShoppingItems([item.id]);
          ActionToast.show(context, '${item.title} hidden from $activeStore', () => trip.unbanishShoppingItems([item.id]));
        }
      },
      child: ListItemCard(
        title: item.title,
        quantity: item.quantity,
        unit: item.unit,
        nWrap: item.nWrap,
        nTagRows: item.nTagRows > 0 ? item.nTagRows : 1,
        attributeRows: item.attributeRows,
        type: item.type,
        category: item.category,
        sortMode: SortMode.categories,
        isHighlighted: false,
        isBatchModeActive: isBatchMode,
        isBatchSelected: lists.selectedItemIds.contains(item.id),
        isFluidEditing: lists.editItemId == item.id,
        isCheckingOff: lists.isCheckingOff(item.id),
        pillReveal: lists.compactReveal,
        collapse: lists.checkoffCue.heightFactor(item.id),
        onTap: () {
          if (isBatchMode) {
            lists.toggleSelection(item.id);
          } else {
            lists.clearAllInteractions();
            lists.setEditItem(item.id);
            lists.setFullEditRequest(true);
          }
        },
        onCheck: () => _checkOff(context),
        onToggleSelection: () => lists.toggleSelection(item.id),
      ),
    );
  }

  void _checkOff(BuildContext context) {
    if (lists.isCheckingOff(item.id)) return;
    trip.toggleShoppingItemsCompletion([item.id]);
    ActionToast.show(context, '${item.title} checked off', () => lists.cancelCheckoff([item.id]));
  }
}
