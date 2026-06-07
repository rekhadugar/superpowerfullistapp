import 'package:flutter/material.dart';
import 'package:listicle_v2/widgets/share_list_sheet.dart';
import 'package:provider/provider.dart';
import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../engine/sort_mode_engine.dart';

class MainOptionsSheet extends StatelessWidget {
  const MainOptionsSheet({super.key});

  Widget _buildGroupButton(BuildContext context, String label, SortMode mode, SortMode currentMode, ListProvider provider) {
    final isSelected = mode == currentMode;
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () {
        provider.setSortMode(mode);
        Navigator.pop(context);
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryAction : theme.cardColor,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: isSelected ? AppColors.primaryAction : theme.dividerColor,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : theme.textTheme.titleMedium?.color,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            fontSize: 14.0,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ListProvider>();
    final macroProvider = context.watch<MacroListProvider>();
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);

    // ALIAS MAPPING: Fetch dynamic taxonomy labels
    final typeId = macroProvider.activeList?.typeId ?? 'sys_shopping';
    final appType = settings.getTypeById(typeId);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 16.0,
        top: 16.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 16.0),
              decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2.0)
              ),
            ),
          ),

          // Search & Share Actions
          ListTile(
            leading: Icon(Icons.search_rounded, color: theme.textTheme.titleMedium?.color),
            title: Text('Search on the list', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              // TODO: Implement Search
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primaryAction),
            title: Text('Share List', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.primaryAction)),
            onTap: () {
              Navigator.pop(context); // Close the options sheet first
              final activeList = context.read<MacroListProvider>().activeList;
              if (activeList != null) {
                ShareListSheet.show(context, activeList); // Open the share sheet
              }
            },
          ),

          Divider(color: theme.dividerColor, height: 24.0, thickness: 1.0),

          // Grouping Options
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
            child: Text(
              'Group items by',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                // FIXED: Inject dynamic taxonomy labels for the list grouping modes
                _buildGroupButton(context, appType.axis2Label, SortMode.categories, provider.currentSortMode, provider),
                _buildGroupButton(context, appType.axis1Label, SortMode.types, provider.currentSortMode, provider),
                _buildGroupButton(context, 'A-Z', SortMode.az, provider.currentSortMode, provider),
                _buildGroupButton(context, 'Custom Layout', SortMode.customFlat, provider.currentSortMode, provider),
              ],
            ),
          ),

          Divider(color: theme.dividerColor, height: 32.0, thickness: 1.0),

          // View & List Actions
          SwitchListTile(
            secondary: Icon(Icons.grid_view_rounded, color: theme.textTheme.titleMedium?.color),
            title: Text('Compact view', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            value: provider.isCompactView,
            activeThumbColor: AppColors.primaryAction,
            onChanged: (val) {
              provider.toggleCompactView();
            },
          ),
          ListTile(
            leading: Icon(Icons.checklist_rounded, color: theme.textTheme.titleMedium?.color),
            title: Text('Check off all items', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            onTap: () {
              provider.checkAllActiveItems();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.fact_check_outlined, color: theme.textTheme.titleMedium?.color),
            title: Text('View checked items', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              // TODO: Navigate to Archive Screen
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded, color: AppColors.destructiveAction),
            title: Text('Delete purchased items', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.destructiveAction, fontWeight: FontWeight.w600)),
            onTap: () {
              provider.deleteCompletedItems();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}