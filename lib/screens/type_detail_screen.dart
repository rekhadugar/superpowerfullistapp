import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/canonical_aisles.dart';
import '../engine/completion_history.dart';
import '../models/app_list_type.dart';
import '../models/macro_list.dart';
import '../models/settings_models.dart';
import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/appear_surface.dart';
import '../widgets/app_back_button.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/slide_page_route.dart';
import '../widgets/list_selection_card.dart';
import 'store_aisle_path_screen.dart';

class TypeDetailScreen extends StatefulWidget {
  final AppListType listType;
  const TypeDetailScreen({super.key, required this.listType});

  @override
  State<TypeDetailScreen> createState() => _TypeDetailScreenState();
}

class _TypeDetailScreenState extends State<TypeDetailScreen> with SingleTickerProviderStateMixin {
  bool _requiresSyncOnExit = false;

  late TabController _tabController;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging && _selectedIds.isNotEmpty) {
        setState(() => _selectedIds.clear());
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final macroProvider = context.read<MacroListProvider>();
      final listProvider = context.read<ListProvider>();
      final settings = context.read<SettingsProvider>();

      if (macroProvider.activeList?.typeId == widget.listType.id) {
        _requiresSyncOnExit = true;

        final Set<String> existingA1 = {};
        final Set<String> existingA2 = {};

        for (var item in listProvider.activeItems) {
          existingA1.add(item.type);
          existingA2.add(item.category);
        }
        for (var item in listProvider.checkedDisplayList) {
          if (item is CheckedHistoryEntry) {
            existingA1.add(item.item.type);
            existingA2.add(item.item.category);
          }
        }

        for (String s in existingA1) {
          if (s.toLowerCase() == 'any') continue;
          if (!settings.getAxis1Groups(widget.listType.id).any((g) => g.name.toLowerCase() == s.toLowerCase())) {
            settings.addGroup(widget.listType.id, s, '', isAxis1: true);
          }
        }
        for (String c in existingA2) {
          if (c.toLowerCase() == 'everything else') continue;
          if (!settings.getAxis2Groups(widget.listType.id).any((g) => g.name.toLowerCase() == c.toLowerCase())) {
            settings.addGroup(widget.listType.id, c, '', isAxis1: false);
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickFallbackAisle(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final names = settings.getAxis2Groups(widget.listType.id).map((group) => group.name).toList();
    final picked = await showModalBottomSheet<String>(
      context: context,
      sheetAnimationStyle: sheetMotion,
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            children: [
              for (final name in names)
                ListTile(
                  title: Text(name),
                  trailing: name == settings.fallbackAisle ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(ctx, name),
                ),
            ],
          ),
        );
      },
    );
    if (picked != null) settings.setFallbackAisle(picked);
  }

  void _triggerSyncOnExit(BuildContext context) {
    if (_requiresSyncOnExit && context.mounted) {
      final settings = context.read<SettingsProvider>();
      context.read<ListProvider>().syncWithGlobalSettings(
        settings.getAxis1Groups(widget.listType.id).map((g) => g.name).toList(),
        settings.getAxis2Groups(widget.listType.id).map((g) => g.name).toList(),
      );
    }
  }

  void _deleteSelectedItems() {
    final settings = context.read<SettingsProvider>();
    final macros = context.read<MacroListProvider>();
    final uid = AuthService.currentUserId;

    for (String id in _selectedIds) {
      if (_tabController.index == 0) {
        // FIXED: Enforce ownership in batch operations
        final targetList = macros.lists.firstWhere((l) => l.id == id);
        if (targetList.ownerId == uid) {
          macros.deleteList(id);
        } else {
          macros.leaveList(id);
        }
      } else if (_tabController.index == 1) {
        settings.deleteGroup(widget.listType.id, id, isAxis1: true);
      } else {
        settings.deleteGroup(widget.listType.id, id, isAxis1: false);
      }
    }
    setState(() => _selectedIds.clear());
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _showEditListSheet(BuildContext context, MacroList list) {
    final nameCtrl = TextEditingController(text: list.name);
    final uid = AuthService.currentUserId;
    final isOwner = list.ownerId == uid; // NEW: Check ownership

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: sheetMotion,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, top: 24, left: 24, right: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit List', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(controller: nameCtrl, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'List Name', border: OutlineInputBorder())),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel'))),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryAction, padding: const EdgeInsets.symmetric(vertical: 16)),
                    onPressed: () {
                      if (nameCtrl.text.isNotEmpty) {
                        context.read<MacroListProvider>().updateList(list.id, nameCtrl.text);
                        Navigator.pop(ctx);
                      }
                    },
                    child: Text('Save', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(color: Colors.white)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: AppColors.destructiveAction),
                // FIXED: Dynamic icon and label based on ownership
                icon: Icon(isOwner ? Icons.delete_outline : Icons.exit_to_app),
                label: Text(isOwner ? 'Delete List' : 'Leave List'),
                onPressed: () {
                  if (isOwner) {
                    context.read<MacroListProvider>().deleteList(list.id);
                  } else {
                    context.read<MacroListProvider>().leaveList(list.id);
                  }
                  Navigator.pop(ctx);
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showEditGroupSheet(BuildContext context, {GroupConfig? group, required bool isAxis1}) {
    final provider = context.read<SettingsProvider>();
    final isEditing = group != null;
    final nameCtrl = TextEditingController(text: group?.name ?? '');
    final subtitleCtrl = TextEditingController(text: group?.subtitle ?? '');
    final label = isAxis1 ? widget.listType.axis1Label : widget.listType.axis2Label;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: sheetMotion,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, top: 24, left: 24, right: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEditing ? 'Edit $label' : 'New $label', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(controller: nameCtrl, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextField(controller: subtitleCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Subtitle (Optional)', border: OutlineInputBorder())),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel'))),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryAction, padding: const EdgeInsets.symmetric(vertical: 16)),
                    onPressed: () {
                      if (nameCtrl.text.isNotEmpty) {
                        if (isEditing) {
                          provider.updateGroup(widget.listType.id, group.id, nameCtrl.text, subtitleCtrl.text, isAxis1: isAxis1);
                        } else {
                          provider.addGroup(widget.listType.id, nameCtrl.text, subtitleCtrl.text, isAxis1: isAxis1);
                        }
                        Navigator.pop(ctx);
                      }
                    },
                    child: Text(isEditing ? 'Save' : 'Create', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(color: Colors.white)),
                  ),
                ),
              ],
            ),
            if (isEditing) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: AppColors.destructiveAction),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                  onPressed: () {
                    provider.deleteGroup(widget.listType.id, group.id, isAxis1: isAxis1);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final macroProvider = context.watch<MacroListProvider>();
    final theme = Theme.of(context);
    final activeLists = macroProvider.lists.where((l) => l.typeId == widget.listType.id).toList();

    final bool isBatchMode = _selectedIds.isNotEmpty;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      appBar: isBatchMode
          ? PageTitleBar(
        title: '${_selectedIds.length} Selected',
        implyBack: false,
        leading: IconButton(
          icon: Icon(Icons.close, color: theme.textTheme.titleMedium?.color),
          onPressed: () => setState(() => _selectedIds.clear()),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: AppColors.destructiveAction),
          onPressed: _deleteSelectedItems,
        ),
      )
          : PageTitleBar(
        title: widget.listType.name,
        implyBack: false,
        leading: AppBackButton(
          onPressed: () {
            _triggerSyncOnExit(context);
            Navigator.pop(context);
          },
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryAction,
          unselectedLabelColor: theme.textTheme.bodyMedium?.color,
          indicatorColor: AppColors.primaryAction,
          tabs: [
            const Tab(text: 'Lists'),
            Tab(text: widget.listType.axis1Label),
            Tab(text: widget.listType.axis2Label),
          ],
        ),
      ),
      body: PopScope(
        canPop: true,
        onPopInvoked: (didPop) {
          if (didPop) _triggerSyncOnExit(context);
        },
        child: TabBarView(
          controller: _tabController,
          children: [
            // TAB 1: LIST REORDERING
            activeLists.isEmpty
                ? const Center(child: Text('No lists of this type yet.'))
                : ReorderableListView.builder(
              padding: const EdgeInsets.only(bottom: 100),
              itemCount: activeLists.length,
              onReorderItem: (oldIndex, newIndex) {
                macroProvider.reorderListsOfType(widget.listType.id, oldIndex, newIndex);
              },
              itemBuilder: (context, index) {
                final list = activeLists[index];
                final isSelected = _selectedIds.contains(list.id);

                return ListTile(
                  key: ValueKey(list.id),
                  tileColor: theme.cardColor,
                  selected: isSelected,
                  selectedTileColor: AppColors.primaryAction.withValues(alpha: 0.1),
                  title: Text(list.name, style: theme.textTheme.titleMedium),
                  leading: isBatchMode
                      ? Checkbox(value: isSelected, activeColor: AppColors.primaryAction, onChanged: (_) => _toggleSelection(list.id))
                      : ListMark(icon: widget.listType.icon),
                  trailing: const Icon(Icons.drag_handle_rounded, color: Colors.grey),
                  onLongPress: () {
                    if (!isBatchMode) _toggleSelection(list.id);
                  },
                  onTap: () {
                    if (isBatchMode) {
                      _toggleSelection(list.id);
                    } else {
                      _showEditListSheet(context, list);
                    }
                  },
                );
              },
            ),

            // TAB 2: AXIS 1
            Column(
              children: [
                SwitchListTile(
                  title: const Text('Anchor "Any" to Top'),
                  value: settings.getAnchorAxis1(widget.listType.id),
                  activeThumbColor: AppColors.primaryAction,
                  onChanged: (val) => settings.toggleAnchor(widget.listType.id, isAxis1: true),
                ),
                const Divider(height: 1, thickness: 1),
                Expanded(
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: settings.getAxis1Groups(widget.listType.id).length,
                    onReorderItem: (oldIdx, newIdx) => settings.reorderGroups(widget.listType.id, oldIdx, newIdx, isAxis1: true),
                    itemBuilder: (context, index) => _buildGroupTile(context, settings.getAxis1Groups(widget.listType.id)[index], index, isAxis1: true),
                  ),
                ),
              ],
            ),

            // TAB 3: AXIS 2
            Column(
              children: [
                if (widget.listType.id == shoppingTypeId)
                  ListTile(
                    title: const Text('Default aisle'),
                    subtitle: Text(context.watch<SettingsProvider>().fallbackAisle),
                    onTap: () => _pickFallbackAisle(context),
                  ),
                SwitchListTile(
                  title: const Text('Anchor "Everything Else" to Top'),
                  value: settings.getAnchorAxis2(widget.listType.id),
                  activeThumbColor: AppColors.primaryAction,
                  onChanged: (val) => settings.toggleAnchor(widget.listType.id, isAxis1: false),
                ),
                const Divider(height: 1, thickness: 1),
                Expanded(
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: settings.getAxis2Groups(widget.listType.id).length,
                    onReorderItem: (oldIdx, newIdx) => settings.reorderGroups(widget.listType.id, oldIdx, newIdx, isAxis1: false),
                    itemBuilder: (context, index) => _buildGroupTile(context, settings.getAxis2Groups(widget.listType.id)[index], index, isAxis1: false),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),

      floatingActionButton: isBatchMode ? const SizedBox.shrink() : Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppSurfaces.accent,
          boxShadow: AppSurfaces.accentLift,
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
          if (_tabController.index == 0) {
            final uid = AuthService.currentUserId!;
            final currentUser = FirebaseAuth.instance.currentUser;
            final displayName = currentUser?.displayName ?? 'Creator';

            _showEditListSheet(context, MacroList(
              id: DateTime.now().toString(),
              name: '',
              typeId: widget.listType.id,
              createdAt: DateTime.now(),
              editors: [uid],
              ownerId: uid,
              editorProfiles: {uid: displayName}, // FIXED: Now passes the required map
            ));
          } else {
            _showEditGroupSheet(context, isAxis1: _tabController.index == 1);
          }
            },
            child: const Icon(Icons.add, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupTile(BuildContext context, GroupConfig group, int index, {required bool isAxis1}) {
    final theme = Theme.of(context);
    final isBatchMode = _selectedIds.isNotEmpty;
    final isSelected = _selectedIds.contains(group.id);

    final tile = ListTile(
      key: ValueKey(group.id),
      tileColor: theme.cardColor,
      selected: isSelected,
      selectedTileColor: AppColors.primaryAction.withValues(alpha: 0.1),
      title: Text(group.name, style: theme.textTheme.titleMedium),
      subtitle: group.subtitle.isNotEmpty ? Text(group.subtitle) : null,
      leading: group.isLocked
          ? const Icon(Icons.lock_outline, color: Colors.grey)
          : isBatchMode
          ? Checkbox(value: isSelected, activeColor: AppColors.primaryAction, onChanged: (_) => _toggleSelection(group.id))
          : null,
      trailing: group.isLocked
          ? const SizedBox.shrink()
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isAxis1)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Order ${widget.listType.axis2Label}',
                    icon: const Icon(Icons.alt_route, color: Colors.grey),
                    onPressed: () {
                      Navigator.push(
                        context,
                        SlidePageRoute(
                          slide: PageSlide.fromRight,
                          builder: (_) => StoreAislePathScreen(
                            typeId: widget.listType.id,
                            storeName: group.name,
                            axis1Label: widget.listType.axis1Label,
                            axis2Label: widget.listType.axis2Label,
                          ),
                        ),
                      );
                    },
                  ),
                ReorderableDragStartListener(index: index, child: const Icon(Icons.drag_handle_rounded, color: Colors.grey)),
              ],
            ),
      onLongPress: group.isLocked ? null : () {
        if (!isBatchMode) _toggleSelection(group.id);
      },
      onTap: group.isLocked ? null : () {
        if (isBatchMode) {
          _toggleSelection(group.id);
        } else {
          _showEditGroupSheet(context, group: group, isAxis1: isAxis1);
        }
      },
    );

    if (group.isLocked) return tile;

    return Dismissible(
      key: ValueKey('dismiss_${group.id}'),
      direction: DismissDirection.endToStart,
      background: Container(color: AppColors.destructiveAction, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete_outline, color: Colors.white)),
      onDismissed: (_) => context.read<SettingsProvider>().deleteGroup(widget.listType.id, group.id, isAxis1: isAxis1),
      child: Column(children: [tile, const Divider(height: 1, indent: 16)]),
    );
  }
}