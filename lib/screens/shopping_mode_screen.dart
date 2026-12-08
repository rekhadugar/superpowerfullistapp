// Location: lib/screens/shopping_mode_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/aisle_path.dart';
import '../engine/shopping_mode_engine.dart';
import '../engine/sort_mode_engine.dart';
import '../models/list_item.dart';
import '../providers/list_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/shopping_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/fluid_edit_sheet.dart';
import '../widgets/list_item_card.dart';
import '../widgets/swipe_action_wrapper.dart';
import 'completed_items_screen.dart';

class ShoppingModeScreen extends StatefulWidget {
  const ShoppingModeScreen({super.key});

  @override
  State<ShoppingModeScreen> createState() => _ShoppingModeScreenState();
}

class _ShoppingModeScreenState extends State<ShoppingModeScreen> {

  void _showActionToast(BuildContext context, String message, VoidCallback? onUndo) {
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        padding: EdgeInsets.zero,
        behavior: SnackBarBehavior.fixed,
        backgroundColor: theme.colorScheme.inverseSurface,
        elevation: 0,
        content: SizedBox(
          height: 70.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(message, style: TextStyle(color: theme.colorScheme.onInverseSurface, fontWeight: FontWeight.bold))),

                if (onUndo != null)
                  TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      onUndo();
                    },
                    child: const Text('Undo', style: TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildItemCard(ListItem item, String activeStore, ShoppingProvider trip, ListProvider lists, {bool isHidden = false}) {
    final isBatchMode = lists.selectedItemIds.isNotEmpty;

    return SwipeActionWrapper(
      itemId: item.id,
      requireConfirm: true,
      isBatchModeActive: isBatchMode,
      menuColor: isHidden ? AppColors.primaryAction : Colors.orange,
      menuIcon: isHidden ? Icons.visibility : Icons.visibility_off,
      menuLabel: isHidden ? 'Tap To Unhide' : 'Tap To Hide',
      onCheckout: () {
        trip.toggleShoppingItemsCompletion([item.id]);
        _showActionToast(
            context,
            '${item.title} checked off',
                () => trip.restoreShoppingItems([item.id])
        );
      },
      onEdit: () {
        lists.clearAllInteractions();
        lists.setEditItem(item.id);
        lists.setFullEditRequest(true);
      },
      onDelete: () {
        if (isHidden) {
          trip.unbanishShoppingItems([item.id]);
          _showActionToast(
              context,
              '${item.title} restored to $activeStore',
                  () => trip.banishShoppingItems([item.id])
          );
        } else {
          trip.banishShoppingItems([item.id]);
          _showActionToast(
              context,
              '${item.title} hidden from $activeStore',
                  () => trip.unbanishShoppingItems([item.id])
          );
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
        onTap: () {
          if (isBatchMode) {
            lists.toggleSelection(item.id);
          } else {
            lists.clearAllInteractions();
            lists.setEditItem(item.id);
            lists.setFullEditRequest(true);
          }
        },
        onCheck: () {
          trip.toggleShoppingItemsCompletion([item.id]);
          _showActionToast(
              context,
              '${item.title} checked off',
                  () => trip.restoreShoppingItems([item.id])
          );
        },
        onToggleSelection: () => lists.toggleSelection(item.id),
      ),
    );
  }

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
        appBar: AppBar(title: const Text('Shopping Mode'), backgroundColor: theme.cardColor, elevation: 0),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (trip.activeShoppingStore == null) {
      final availableShops = ShoppingModeEngine.getAvailableShops(trip.shoppingModeItems);
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(title: const Text('Shopping Mode'), backgroundColor: theme.cardColor, elevation: 0),
        body: availableShops.isEmpty
            ? const Center(child: Text('No active shopping items found.'))
            : ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            const Text('Where are you shopping?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            ...availableShops.map((shop) => Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.cardColor,
                  foregroundColor: theme.textTheme.bodyMedium?.color,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => trip.setShoppingStore(shop),
                child: Text(shop, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            )),
          ],
        ),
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

    return Stack(
      children: [
        Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          // FIXED: Contextual AppBar for Shopping Mode
          appBar: isBatchMode
              ? AppBar(
            backgroundColor: theme.cardColor,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.close, color: theme.textTheme.titleMedium?.color),
              onPressed: () => listProvider.clearSelection(),
            ),
            title: Text(
              '${listProvider.selectedItemIds.length} Selected',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            actions: [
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
                    _showActionToast(context, '${ids.length} items deleted', () => trip.restoreDeletedShoppingItems(ids));
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: AppColors.destructiveAction, size: 20),
                        SizedBox(width: 12),
                        Text('Delete Selected', style: TextStyle(color: AppColors.destructiveAction, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          )
              : AppBar(
            backgroundColor: theme.cardColor,
            elevation: 0,
            leading: IconButton(
                icon: Icon(Icons.close, color: theme.textTheme.titleMedium?.color),
                onPressed: () {
                  listProvider.clearSelection();
                  trip.setShoppingStore(null);
                }
            ),
            title: Text(trip.activeShoppingStore!, style: const TextStyle(fontWeight: FontWeight.bold)),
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
                            const Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Center(child: Text('You have collected all items for this store! 🎉', textAlign: TextAlign.center, style: TextStyle(fontSize: 18))),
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
                            delegate: _CategoryHeaderDelegate(category, theme.scaffoldBackgroundColor),
                          ),
                          SliverList(
                            delegate: SliverChildListDelegate([
                              ...mainItems.map((item) => _buildItemCard(item, trip.activeShoppingStore!, trip, listProvider)),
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
                                        title: Text('Also available here (${alsoAvailable.length})', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                                        children: alsoAvailable.map((item) => _buildItemCard(item, trip.activeShoppingStore!, trip, listProvider)).toList(),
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
                                  title: const Text('All Other Shopping Items', style: TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: const Text('From different aisles or stores', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                  children: orphanedCategories.expand((category) {
                                    final items = result.alsoAvailableByCategory[category] ?? [];
                                    return [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 16.0, bottom: 4.0, left: 8.0),
                                        child: Align(alignment: Alignment.centerLeft, child: Text(category.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.0))),
                                      ),
                                      ...items.map((item) => _buildItemCard(item, trip.activeShoppingStore!, trip, listProvider))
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
                                  title: Text('Hidden from this store (${result.excludedItems.length})', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                                  children: result.excludedItems.map((item) => Opacity(opacity: 0.5, child: _buildItemCard(item, trip.activeShoppingStore!, trip, listProvider, isHidden: true))).toList(),
                                ),
                              ),
                            ),
                          ),
                        ],

                        if (trip.shoppingCompletedItems.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 32.0, bottom: 24.0),
                            child: TextButton.icon(
                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompletedItemsScreen(isShoppingMode: true))),
                              icon: Icon(Icons.history_rounded, color: theme.textTheme.bodyMedium?.color),
                              label: Text('View Completed Items', style: theme.textTheme.bodyMedium),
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
                                  label: Text('Unhide', style: TextStyle(color: theme.colorScheme.onInverseSurface, fontWeight: FontWeight.bold)),
                                  onPressed: () {
                                    final hiddenIds = selectedItems.where((i) => i.excludedLocations.map((e)=>e.toLowerCase()).contains(storeLower)).map((i) => i.id).toList();
                                    trip.unbanishShoppingItems(hiddenIds);
                                    _showActionToast(context, '${hiddenIds.length} items restored', () => trip.banishShoppingItems(hiddenIds));
                                  },
                                ),
                              if (hasActive)
                                TextButton.icon(
                                  icon: Icon(Icons.visibility_off, color: theme.colorScheme.onInverseSurface),
                                  label: Text('Hide', style: TextStyle(color: theme.colorScheme.onInverseSurface, fontWeight: FontWeight.bold)),
                                  onPressed: () {
                                    final activeIds = selectedItems.where((i) => !i.excludedLocations.map((e)=>e.toLowerCase()).contains(storeLower)).map((i) => i.id).toList();
                                    trip.banishShoppingItems(activeIds);
                                    _showActionToast(context, '${activeIds.length} items hidden', () => trip.unbanishShoppingItems(activeIds));
                                  },
                                ),
                              if (hasActive)
                                TextButton.icon(
                                  icon: const Icon(Icons.check_circle_outline, color: AppColors.primaryAction),
                                  label: const Text('Check', style: TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.bold)),
                                  onPressed: () {
                                    final activeIds = selectedItems.where((i) => !i.excludedLocations.map((e)=>e.toLowerCase()).contains(storeLower)).map((i) => i.id).toList();
                                    trip.toggleShoppingItemsCompletion(activeIds);
                                    _showActionToast(context, '${activeIds.length} items checked off', () => trip.restoreShoppingItems(activeIds));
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
  final Color backgroundColor;

  _CategoryHeaderDelegate(this.title, this.backgroundColor);

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      alignment: Alignment.bottomLeft,
      child: Text(
        title.toUpperCase(),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryAction.withValues(alpha: 0.8), letterSpacing: 1.2),
      ),
    );
  }

  @override
  double get maxExtent => 50.0;
  @override
  double get minExtent => 50.0;
  @override
  bool shouldRebuild(covariant _CategoryHeaderDelegate oldDelegate) => oldDelegate.title != title;
}