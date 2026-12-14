// Location: lib/screens/shopping_mode_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/aisle_path.dart';
import '../engine/shopping_mode_engine.dart';
import '../providers/list_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/shopping_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/action_toast.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/slide_page_route.dart';
import '../widgets/fluid_edit_sheet.dart';
import '../widgets/section_header.dart';
import '../widgets/shopping_item_tile.dart';
import '../widgets/shopping_store_picker.dart';
import 'completed_items_screen.dart';

class ShoppingModeScreen extends StatefulWidget {
  const ShoppingModeScreen({super.key});

  @override
  State<ShoppingModeScreen> createState() => _ShoppingModeScreenState();
}

class _ShoppingModeScreenState extends State<ShoppingModeScreen> {

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<ShoppingProvider>();
    final listProvider = context.watch<ListProvider>();
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    final safeBottom = MediaQuery.of(context).padding.bottom;

    if (trip.isLoadingShoppingMode) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: const PageTitleBar(title: 'Shopping Mode', implyBack: false),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (trip.activeShoppingStore == null) {
      return ShoppingStorePicker(
        shops: ShoppingModeEngine.getAvailableShops(trip.shoppingModeItems),
        onStore: trip.setShoppingStore,
      );
    }

    final result = ShoppingModeEngine.process(
      allShoppingItems: trip.shoppingModeItems,
      activeStore: trip.activeShoppingStore!,
    );

    final aislePath = settings.aislePathFor('sys_shopping', trip.activeShoppingStore!);
    final List<String> sortedMainCategories = result.mainItemsByCategory.keys.toList()
      ..sort((a, b) => compareByAislePath(a, b, aislePath));

    final List<String> orphanedCategories = result.alsoAvailableByCategory.keys
        .where((k) => !sortedMainCategories.contains(k)).toList()
      ..sort((a, b) => compareByAislePath(a, b, aislePath));

    final isBatchMode = listProvider.selectedItemIds.isNotEmpty;
    final headerHeight = FluidGeometry(MediaQuery.textScalerOf(context).scale(1.0)).headerHeight;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          // FIXED: Contextual AppBar for Shopping Mode
          appBar: isBatchMode
              ? PageTitleBar(
            title: '${listProvider.selectedItemIds.length} Selected',
            implyBack: false,
            leading: IconButton(
              icon: Icon(Icons.close, color: theme.textTheme.titleMedium?.color),
              onPressed: () => listProvider.clearSelection(),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.select_all, color: theme.textTheme.titleMedium?.color),
                  tooltip: 'Select All',
                  onPressed: () {
                    final allIds = <String>[];
                    for (var items in result.mainItemsByCategory.values) {
                      allIds.addAll(items.map((e) => e.id));
                    }
                    for (var items in result.alsoAvailableByCategory.values) {
                      allIds.addAll(items.map((e) => e.id));
                    }
                    listProvider.selectAll(allIds);
                  },
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: theme.textTheme.titleMedium?.color),
                  onSelected: (String value) {
                    if (value == 'delete') {
                      final ids = listProvider.selectedItemIds.toList();
                      trip.deleteShoppingItems(ids);
                      ActionToast.show(context, '${ids.length} items deleted', () => trip.restoreDeletedShoppingItems(ids));
                    }
                  },
                  itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete_outline, color: AppColors.destructiveAction, size: 20),
                          const SizedBox(width: 12),
                          Text('Delete Selected', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.destructiveAction)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
              : PageTitleBar(
            title: trip.activeShoppingStore!,
            implyBack: false,
            leading: IconButton(
                icon: Icon(Icons.close, color: theme.textTheme.titleMedium?.color),
                onPressed: () {
                  listProvider.clearSelection();
                  trip.setShoppingStore(null);
                }
            ),
          ),
          body: Stack(
            children: [
              Positioned.fill(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.zero,
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          if (result.mainItemsByCategory.isEmpty && result.alsoAvailableByCategory.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Center(child: Text('You have collected all items for this store! 🎉', textAlign: TextAlign.center, style: theme.textTheme.bodyMedium)),
                            ),
                        ]),
                      ),
                    ),

                    ...sortedMainCategories.map((category) {
                      final mainItems = result.mainItemsByCategory[category] ?? [];
                      final alsoAvailable = result.alsoAvailableByCategory[category] ?? [];

                      return SliverMainAxisGroup(
                        slivers: [
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _CategoryHeaderDelegate(
                              category,
                              headerHeight,
                              compact: listProvider.isCompactView,
                              onCompactToggle: listProvider.toggleCompactView,
                            ),
                          ),
                          SliverList(
                            delegate: SliverChildListDelegate([
                              ...mainItems.map((item) => ShoppingItemTile(item: item, activeStore: trip.activeShoppingStore!, trip: trip, lists: listProvider)),
                              if (alsoAvailable.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                                  child: Theme(
                                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                    child: Material(
                                      color: theme.cardColor,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
                                      clipBehavior: Clip.antiAlias,
                                      child: ExpansionTile(
                                        title: Text(
                                          'Also available here (${alsoAvailable.length})',
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            color: AppColors.primaryAction.withValues(alpha: 0.8),
                                            fontSize: AppConstants.headerFontSize,
                                          ),
                                        ),
                                        children: alsoAvailable.map((item) => ShoppingItemTile(item: item, activeStore: trip.activeShoppingStore!, trip: trip, lists: listProvider)).toList(),
                                      ),
                                    ),
                                  ),
                                ),
                            ]),
                          ),
                        ],
                      );
                    }),

                    SliverList(
                      delegate: SliverChildListDelegate([
                        if (orphanedCategories.isNotEmpty) ...[
                          const Divider(height: 64, thickness: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0),
                            child: Theme(
                              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                              child: Material(
                                color: Colors.transparent,
                                child: ExpansionTile(
                                  iconColor: AppColors.primaryAction,
                                  collapsedIconColor: theme.textTheme.bodyMedium?.color,
                                  title: Text(
                                    'All Other Shopping Items',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.primaryAction.withValues(alpha: 0.8),
                                      fontSize: AppConstants.headerFontSize,
                                    ),
                                  ),
                                  subtitle: Text('From different aisles or stores', style: theme.textTheme.bodyMedium),
                                  children: orphanedCategories.expand((category) {
                                    final items = result.alsoAvailableByCategory[category] ?? [];
                                    return [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 16.0, bottom: 4.0, left: 8.0),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            category.toUpperCase(),
                                            style: theme.textTheme.labelSmall?.copyWith(
                                              color: AppColors.primaryAction.withValues(alpha: 0.8),
                                              fontSize: AppConstants.headerFontSize,
                                            ),
                                          ),
                                        ),
                                      ),
                                      ...items.map((item) => ShoppingItemTile(item: item, activeStore: trip.activeShoppingStore!, trip: trip, lists: listProvider))
                                    ];
                                  }).toList(),
                                ),
                              ),
                            ),
                          ),
                        ],

                        if (result.excludedItems.isNotEmpty) ...[
                          const Divider(height: 64, thickness: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0),
                            child: Theme(
                              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                              child: Material(
                                color: Colors.transparent,
                                child: ExpansionTile(
                                  iconColor: Colors.grey,
                                  collapsedIconColor: Colors.grey,
                                  title: Text(
                                    'Hidden from this store (${result.excludedItems.length})',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.primaryAction.withValues(alpha: 0.8),
                                      fontSize: AppConstants.headerFontSize,
                                    ),
                                  ),
                                  children: result.excludedItems.map((item) => Opacity(opacity: 0.5, child: ShoppingItemTile(item: item, activeStore: trip.activeShoppingStore!, trip: trip, lists: listProvider, isHidden: true))).toList(),
                                ),
                              ),
                            ),
                          ),
                        ],

                        if (trip.shoppingCompletedItems.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 32.0, bottom: 24.0),
                            child: TextButton.icon(
                              onPressed: () => Navigator.push(context, SlidePageRoute(builder: (_) => const CompletedItemsScreen(isShoppingMode: true), slide: PageSlide.fromRight)),
                              icon: Icon(Icons.history_rounded, color: theme.textTheme.bodyMedium?.color),
                              label: Text('View Recent Items', style: theme.textTheme.bodyMedium),
                            ),
                          ),
                        ]
                      ]),
                    ),

                    SliverToBoxAdapter(
                      child: SizedBox(height: isBatchMode ? 150 : AppConstants.listBottomClearance + safeBottom),
                    ),
                  ],
                ),
              ),

              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                left: 16.0,
                right: 16.0,
                bottom: isBatchMode ? safeBottom + 16.0 : -150.0,
                child: Material(
                  elevation: 8.0,
                  borderRadius: BorderRadius.circular(16.0),
                  color: theme.colorScheme.inverseSurface,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                    child: Builder(
                        builder: (context) {
                          final selectedItems = trip.shoppingModeItems.where((i) => listProvider.selectedItemIds.contains(i.id)).toList();
                          final storeLower = trip.activeShoppingStore!.toLowerCase();

                          final hasHidden = selectedItems.any((i) => i.excludedLocations.map((e)=>e.toLowerCase()).contains(storeLower));
                          final hasActive = selectedItems.any((i) => !i.excludedLocations.map((e)=>e.toLowerCase()).contains(storeLower));

                          // FIXED: Re-organized to only show the primary inline actions (Hide/Unhide/Check)
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              if (hasHidden)
                                TextButton.icon(
                                  icon: Icon(Icons.visibility, color: theme.colorScheme.onInverseSurface),
                                  label: Text('Unhide', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onInverseSurface)),
                                  onPressed: () {
                                    final hiddenIds = selectedItems.where((i) => i.excludedLocations.map((e)=>e.toLowerCase()).contains(storeLower)).map((i) => i.id).toList();
                                    trip.unbanishShoppingItems(hiddenIds);
                                    ActionToast.show(context, '${hiddenIds.length} items restored', () => trip.banishShoppingItems(hiddenIds));
                                  },
                                ),
                              if (hasActive)
                                TextButton.icon(
                                  icon: Icon(Icons.visibility_off, color: theme.colorScheme.onInverseSurface),
                                  label: Text('Hide', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onInverseSurface)),
                                  onPressed: () {
                                    final activeIds = selectedItems.where((i) => !i.excludedLocations.map((e)=>e.toLowerCase()).contains(storeLower)).map((i) => i.id).toList();
                                    trip.banishShoppingItems(activeIds);
                                    ActionToast.show(context, '${activeIds.length} items hidden', () => trip.unbanishShoppingItems(activeIds));
                                  },
                                ),
                              if (hasActive)
                                TextButton.icon(
                                  icon: const Icon(Icons.check_circle_outline, color: AppColors.primaryAction),
                                  label: Text('Check', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction)),
                                  onPressed: () {
                                    final activeIds = selectedItems.where((i) => !i.excludedLocations.map((e)=>e.toLowerCase()).contains(storeLower)).map((i) => i.id).toList();
                                    trip.toggleShoppingItemsCompletion(activeIds);
                                    ActionToast.show(context, '${activeIds.length} items checked off', () => listProvider.cancelCheckoff(activeIds));
                                  },
                                ),
                            ],
                          );
                        }
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const FluidEditSheet(),
      ],
    );
  }
}

class _CategoryHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final double height;
  final bool compact;
  final VoidCallback onCompactToggle;

  _CategoryHeaderDelegate(
    this.title,
    this.height, {
    required this.compact,
    required this.onCompactToggle,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SectionHeader(
      title: title,
      compact: compact,
      onCompactToggle: onCompactToggle,
    );
  }

  @override
  double get maxExtent => height;
  @override
  double get minExtent => height;
  @override
  bool shouldRebuild(covariant _CategoryHeaderDelegate oldDelegate) =>
      oldDelegate.title != title || oldDelegate.height != height || oldDelegate.compact != compact;
}