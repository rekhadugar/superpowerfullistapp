import 'package:flutter/material.dart';

import '../engine/sort_mode_engine.dart';
import '../models/list_item.dart';
import 'list_item_card.dart';
import 'swipe_action_wrapper.dart';

/// One row in the open list or the completed list.
/// Dragging is optional. The caller owns what check, edit, and delete do.
class ListItemEntry extends StatelessWidget {
  final ListItem item;
  final int dragIndex;
  final bool canDrag;
  final SortMode sortMode;
  final bool isHighlighted;
  final int highlightToken;
  final bool isBatchMode;
  final bool isSelected;
  final bool isEditing;
  final double pillReveal;
  final bool isCheckingOff;
  final double collapse;
  final bool isCompletedScreen;
  final String swipeKey;
  /// Identifies the open swipe when the same item id can exist on two lists.
  final String? swipeItemId;
  /// Shown beside the store or category pill on a combined view.
  final String? sourceListName;
  final VoidCallback onCheck;
  final VoidCallback onOpen;
  final VoidCallback onToggleSelection;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ListItemEntry({
    super.key,
    required this.item,
    required this.sortMode,
    required this.swipeKey,
    this.swipeItemId,
    this.sourceListName,
    required this.onCheck,
    required this.onOpen,
    required this.onToggleSelection,
    required this.onEdit,
    required this.onDelete,
    this.dragIndex = 0,
    this.canDrag = false,
    this.isHighlighted = false,
    this.highlightToken = 0,
    this.isBatchMode = false,
    this.isSelected = false,
    this.isEditing = false,
    this.pillReveal = 1,
    this.isCheckingOff = false,
    this.collapse = 1,
    this.isCompletedScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    final card = SwipeActionWrapper(
      key: ValueKey(swipeKey),
      itemId: swipeItemId ?? item.id,
      requireConfirm: true,
      isBatchModeActive: isBatchMode,
      isCompletedScreen: isCompletedScreen,
      onCheckout: onCheck,
      onEdit: onEdit,
      onDelete: onDelete,
      child: ListItemCard(
        title: item.title,
        nWrap: item.nWrap,
        nTagRows: item.nTagRows,
        attributeRows: item.attributeRows,
        type: item.type,
        category: item.category,
        sourceListName: sourceListName,
        sortMode: sortMode,
        quantity: item.quantity,
        unit: item.unit,
        isHighlighted: isHighlighted,
        highlightToken: highlightToken,
        isDragging: false,
        isBatchModeActive: isBatchMode,
        isBatchSelected: isSelected,
        isFluidEditing: isEditing,
        pillReveal: pillReveal,
        isCheckingOff: isCheckingOff,
        collapse: collapse,
        onCheck: onCheck,
        onTap: onOpen,
        onToggleSelection: onToggleSelection,
      ),
    );

    if (!canDrag) return card;
    return ReorderableDelayedDragStartListener(
      index: dragIndex,
      child: card,
    );
  }
}
