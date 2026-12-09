import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/completion_history.dart';
import '../engine/sticky_header_engine.dart';
import '../models/list_item.dart';
import '../providers/list_provider.dart';
import '../providers/shopping_provider.dart';
import '../theme/app_constants.dart';
import '../widgets/action_toast.dart';
import '../widgets/batch_action_bar.dart';
import '../widgets/fluid_edit_sheet.dart';
import '../widgets/list_item_entry.dart';
import '../widgets/section_header.dart';
import '../widgets/sticky_phantom_header.dart';

class CompletedItemsScreen extends StatefulWidget {
  final bool isShoppingMode; // NEW: Context flag

  const CompletedItemsScreen({super.key, this.isShoppingMode = false});

  @override
  State<CompletedItemsScreen> createState() => _CompletedItemsScreenState();
}

class _CompletedItemsScreenState extends State<CompletedItemsScreen> {
  late ScrollController _scrollController;
  final ValueNotifier<PhantomHeaderData> _phantomHeaderState = ValueNotifier(const PhantomHeaderData());

  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _phantomHeaderState.dispose();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ListProvider>().clearAllInteractions();
      }
    });

    super.dispose();
  }

  void _onScroll() {
    final provider = context.read<ListProvider>();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final newHeaderData = StickyHeaderEngine.calculatePhantomHeader(
      _scrollController.offset,
      provider.checkedCumulativeYOffsets,
      provider.checkedDisplayList,
      textScaleFactor: textScale,
    );

    if (_phantomHeaderState.value.title != newHeaderData.title ||
        _phantomHeaderState.value.yOffset != newHeaderData.yOffset) {
      _phantomHeaderState.value = newHeaderData;
    }
  }

  // FIXED: Now accepts a dynamic onUndo callback to prevent unmounted context crashes
  @override
  Widget build(BuildContext context) {
    final listProvider = context.watch<ListProvider>();
    final trip = widget.isShoppingMode ? context.watch<ShoppingProvider>() : null;
    final theme = Theme.of(context);
    final double safeBottomPadding = MediaQuery.of(context).padding.bottom;

    // FIXED: Dynamically load the correct array based on context
    List<dynamic> displayList = widget.isShoppingMode
        ? ['Recent Items', ...trip!.shoppingCompletedItems]
        : listProvider.checkedDisplayList;

    return GestureDetector(
      onTap: () {
        if (listProvider.openSwipeItemId.value != null) {
          listProvider.openSwipeItemId.value = null;
        }
      },
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.cardColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.textTheme.titleMedium?.color),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Recent Items',
            style: theme.textTheme.titleLarge,
          ),
        ),
        body: Stack(
          children: [
            displayList.isEmpty
                ? Center(
              child: Text(
                'No recent items yet.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            )
                : NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification notification) {
                if (listProvider.openSwipeItemId.value != null) {
                  listProvider.openSwipeItemId.value = null;
                }
                if (notification is ScrollUpdateNotification && notification.dragDetails != null) {
                  if (listProvider.editItemId != null) {
                    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
                    if (isKeyboardOpen) {
                      FocusManager.instance.primaryFocus?.unfocus();
                    } else {
                      listProvider.setEditItem(null);
                    }
                  }
                }
                return false;
              },
              child: Stack(
                children: [
                  ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.only(
                        top: AppConstants.listTopPadding,
                        bottom: listProvider.isBatchModeActive
                            ? AppConstants.batchModeBottomClearance
                            : safeBottomPadding + AppConstants.listBottomClearance
                    ),
                    itemCount: displayList.length,
                    itemBuilder: (context, index) {
                      final item = displayList[index];

                      if (item is String) {
                        return Container(key: ValueKey('header_$item'), child: SectionHeader(title: item));
                      }

                      if (item is CheckedHistoryEntry) {
                        final entry = item;
                        final row = entry.item;
                        return ListItemEntry(
                          key: ValueKey('swipe_completed_${entry.event.id}'),
                          item: row,
                          swipeKey: 'swipe_completed_${entry.event.id}',
                          isCompletedScreen: true,
                          pillReveal: listProvider.compactReveal,
                          sortMode: listProvider.currentSortMode,
                          isHighlighted: listProvider.flashItemId == row.id,
                          isBatchMode: listProvider.isBatchModeActive,
                          isSelected: listProvider.selectedItemIds.contains(row.id),
                          isEditing: listProvider.editItemId == row.id,
                          onCheck: () {
                            final savedLog = row.completionLog;
                            final savedAt = entry.event.completedAt;
                            listProvider.reactivateFromHistory(row.id);
                            ActionToast.show(
                              context,
                              '${row.title} added back',
                              () => listProvider.completeWithoutHistory(row.id, log: savedLog, completedAt: savedAt),
                            );
                          },
                          onOpen: () {
                            if (listProvider.openSwipeItemId.value != null) {
                              listProvider.openSwipeItemId.value = null;
                            } else if (listProvider.isBatchModeActive) {
                              context.read<ListProvider>().toggleSelection(row.id);
                            } else if (listProvider.editItemId == row.id) {
                              context.read<ListProvider>().setEditItem(null);
                            } else {
                              context.read<ListProvider>().setEditItem(row.id);
                            }
                          },
                          onToggleSelection: () => context.read<ListProvider>().toggleSelection(row.id),
                          onEdit: () {
                            listProvider.clearAllInteractions();
                            listProvider.setEditItem(row.id);
                            listProvider.setFullEditRequest(true);
                          },
                          onDelete: () {
                            final removal = listProvider.deleteHistoryLine(entry.event.id);
                            if (removal == null) return;
                            ActionToast.show(
                              context,
                              '${row.title} removed from recent',
                              () => listProvider.undoDeleteHistoryLine(removal),
                            );
                          },
                        );
                      }

                      if (item is ListItem) {
                        final shopping = widget.isShoppingMode;
                        return ListItemEntry(
                          key: ValueKey('swipe_completed_${item.id}'),
                          item: item,
                          swipeKey: 'swipe_completed_${item.id}',
                          isCompletedScreen: true,
                          pillReveal: listProvider.compactReveal,
                          sortMode: listProvider.currentSortMode,
                          isHighlighted: listProvider.flashItemId == item.id,
                          isBatchMode: listProvider.isBatchModeActive,
                          isSelected: listProvider.selectedItemIds.contains(item.id),
                          isEditing: listProvider.editItemId == item.id,
                          onCheck: () {
                            if (shopping) {
                              trip!.restoreShoppingItems([item.id]);
                              ActionToast.show(context, '${item.title} restored', () => trip.toggleShoppingItemsCompletion([item.id]));
                            } else {
                              final id = listProvider.toggleCompletion(item.id);
                              ActionToast.show(context, '${item.title} restored', () => listProvider.toggleCompletion(id));
                            }
                          },
                          onOpen: () {
                            if (listProvider.openSwipeItemId.value != null) {
                              listProvider.openSwipeItemId.value = null;
                            } else if (listProvider.isBatchModeActive) {
                              context.read<ListProvider>().toggleSelection(item.id);
                            } else if (listProvider.editItemId == item.id) {
                              context.read<ListProvider>().setEditItem(null);
                            } else {
                              context.read<ListProvider>().setEditItem(item.id);
                            }
                          },
                          onToggleSelection: () => context.read<ListProvider>().toggleSelection(item.id),
                          onEdit: () {
                            listProvider.clearAllInteractions();
                            listProvider.setEditItem(item.id);
                            listProvider.setFullEditRequest(true);
                          },
                          onDelete: () {
                            if (shopping) {
                              trip!.deleteShoppingItemPermanently(item.id);
                              ActionToast.show(context, '${item.title} permanently deleted', () => trip.restoreDeletedShoppingItems([item.id]));
                            } else {
                              final id = listProvider.deleteItem(item.id);
                              ActionToast.show(context, '${item.title} permanently deleted', () => listProvider.restoreItems([id]));
                            }
                          },
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  StickyPhantomHeader(state: _phantomHeaderState),
                ],
              ),
            ),

            const FluidEditSheet(),
            const BatchActionBar(isCompletedScreen: true),
          ],
        ),
      ),
    );
  }
}