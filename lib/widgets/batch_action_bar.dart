import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import 'appear_surface.dart';
import '../theme/app_theme.dart';
import 'action_toast.dart';

class BatchActionBar extends StatelessWidget {
  final bool isCompletedScreen;

  const BatchActionBar({
    super.key,
    this.isCompletedScreen = false,
  });

  void _showTargetListSelector(BuildContext context, bool isCopy) {
    final provider = context.read<ListProvider>();
    final macroProvider = context.read<MacroListProvider>();
    final settings = context.read<SettingsProvider>();

    final currentListId = macroProvider.activeListId;
    final typeId = macroProvider.activeList?.typeId ?? 'sys_shopping';
    final currentTypeName = settings.getTypeById(typeId).name;

    // 1. Fetch real lists that are of the same type, strictly excluding the current active list
    final availableLists = macroProvider.lists
        .where((l) => l.typeId == typeId && l.id != currentListId)
        .toList();

    showModalBottomSheet(
      context: context,
      sheetAnimationStyle: sheetMotion,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCopy ? 'Copy to List...' : 'Move to List...',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Showing your other $currentTypeName lists.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),

                // 2. Handle edge case where user only has 1 list total
                if (availableLists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32.0),
                    child: Center(
                      child: Text(
                        'No other lists available.\nCreate a new list first!',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: availableLists.length,
                      itemBuilder: (context, index) {
                        final targetList = availableLists[index];
                        return ListTile(
                          leading: const Icon(Icons.list_alt, color: AppColors.primaryAction),
                          title: Text(targetList.name), // Dynamically inserts real list name
                          onTap: () {
                            if (isCopy) {
                              provider.copySelectedToTargetList(targetList.id);
                            } else {
                              provider.moveSelectedToTargetList(targetList.id);
                            }
                            Navigator.pop(context); // Close the bottom sheet
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ListProvider>();
    final selectedCount = provider.selectedItemIds.length;

    final isVisible = selectedCount > 0;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final theme = Theme.of(context);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      bottom: isVisible ? (safeBottom + 16.0) : -120.0,
      left: 16.0,
      right: 16.0,
      child: Material(
        elevation: 8.0,
        borderRadius: BorderRadius.circular(16.0),
        color: theme.colorScheme.inverseSurface,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (isCompletedScreen) ...[
                TextButton.icon(
                  icon: Icon(Icons.restore, color: theme.colorScheme.onInverseSurface),
                  label: Text('Restore', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onInverseSurface)),
                  onPressed: () {
                    final ids = provider.selectedItemIds.toList();
                    for (final id in ids) {
                      provider.reactivateFromHistory(id);
                    }
                    provider.clearSelection();
                  },
                ),
              ] else ...[
                TextButton.icon(
                  icon: const Icon(Icons.check_circle_outline, color: AppColors.primaryAction),
                  label: Text('Check', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction)),
                  onPressed: () {
                    final ids = provider.checkSelectedItems();
                    if (ids.isNotEmpty) {
                      ActionToast.show(context, '${ids.length} items checked off', () => provider.cancelCheckoff(ids));
                    }
                  },
                ),
                TextButton.icon(
                  icon: Icon(Icons.drive_file_move_outline, color: theme.colorScheme.onInverseSurface),
                  label: Text('Move', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onInverseSurface)),
                  onPressed: () => _showTargetListSelector(context, false),
                ),
                TextButton.icon(
                  icon: Icon(Icons.copy_rounded, color: theme.colorScheme.onInverseSurface),
                  label: Text('Copy', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onInverseSurface)),
                  onPressed: () => _showTargetListSelector(context, true),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}