import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/combined_list.dart';
import '../engine/sort_mode_engine.dart';
import '../providers/combined_list_provider.dart';
import '../providers/list_provider.dart';
import '../theme/app_constants.dart';
import '../widgets/action_toast.dart';
import '../widgets/fluid_edit_sheet.dart';
import '../widgets/list_item_entry.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/section_header.dart';

/// Recent items from every list of the open combined view.
class CombinedRecentScreen extends StatelessWidget {
  const CombinedRecentScreen({super.key});

  Future<void> _openEdit(BuildContext context, SourcedHistoryEntry row, {required bool full}) async {
    final lists = context.read<ListProvider>();
    lists.clearAllInteractions();
    await lists.loadItems(row.listId);
    if (!context.mounted) return;
    lists.setFullEditRequest(full);
    lists.setEditItem(row.entry.item.id);
  }

  @override
  Widget build(BuildContext context) {
    final combined = context.watch<CombinedListProvider>();
    final lists = context.watch<ListProvider>();
    final theme = Theme.of(context);
    final display = combined.recentDisplay(DateTime.now());
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return GestureDetector(
      onTap: () => lists.openSwipeItemId.value = null,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            appBar: const PageTitleBar(title: 'Recent Items'),
            body: display.isEmpty
                ? Center(
                    child: Text(
                      'No recent items yet.',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.only(bottom: safeBottom + AppConstants.listBottomClearance),
                    children: [
                      for (final row in display)
                        if (row is String)
                          SectionHeader(title: row, backgroundColor: Colors.transparent)
                        else if (row is SourcedHistoryEntry)
                          ListItemEntry(
                            key: ValueKey('recent_${row.listId}_${row.entry.event.id}'),
                            item: row.entry.item,
                            sortMode: SortMode.categories,
                            swipeKey: 'swipe_recent_${row.listId}_${row.entry.event.id}',
                            swipeItemId: 'recent_${row.listId}_${row.entry.event.id}',
                            sourceListName: row.listName,
                            isCompletedScreen: true,
                            isEditing: lists.editItemId == row.entry.item.id,
                            onCheck: () {
                              final savedLog = row.entry.item.completionLog;
                              final savedAt = row.entry.event.completedAt;
                              final title = row.entry.item.title;
                              combined.restoreRecent(row.listId, row.entry.item.id);
                              ActionToast.show(
                                context,
                                '$title added back',
                                () => combined.completeWithoutHistory(
                                  row.listId,
                                  row.entry.item.id,
                                  log: savedLog,
                                  completedAt: savedAt,
                                ),
                              );
                            },
                            onOpen: () {
                              if (lists.openSwipeItemId.value != null) {
                                lists.openSwipeItemId.value = null;
                              } else if (lists.editItemId == row.entry.item.id) {
                                lists.setFullEditRequest(false);
                                lists.setEditItem(null);
                              } else {
                                _openEdit(context, row, full: false);
                              }
                            },
                            onToggleSelection: () {},
                            onEdit: () => _openEdit(context, row, full: true),
                            onDelete: () {
                              final removal = combined.deleteHistoryLine(row.listId, row.entry.event.id);
                              if (removal == null) return;
                              ActionToast.show(
                                context,
                                '${row.entry.item.title} removed from recent',
                                () => combined.undoDeleteHistoryLine(removal),
                              );
                            },
                          ),
                    ],
                  ),
          ),
          const FluidEditSheet(),
        ],
      ),
    );
  }
}
