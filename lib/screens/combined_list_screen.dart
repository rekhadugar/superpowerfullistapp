import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/canonical_aisles.dart';
import '../engine/combined_list.dart';
import '../engine/list_selection.dart';
import '../engine/quick_add_merge.dart';
import '../engine/store_offer.dart';
import '../engine/sort_mode_engine.dart';
import '../models/app_list_type.dart';
import '../models/macro_list.dart';
import '../providers/combined_list_provider.dart';
import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../services/category_override_store.dart';
import '../services/dictionary_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/action_toast.dart';
import '../widgets/appear_surface.dart';
import '../widgets/app_back_button.dart';
import '../widgets/fluid_edit_sheet.dart';
import '../widgets/list_item_entry.dart';
import '../widgets/list_picker_flight.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/quick_add_suggestions.dart';
import '../widgets/section_header.dart';
import '../widgets/store_offer_prompt.dart';
import '../widgets/slide_page_route.dart';
import 'combined_recent_screen.dart';

/// Every active item from the shopping lists.
/// Quick add writes to one of those lists. A swipe writes back to the item's list.
class CombinedListScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onShopThis;

  const CombinedListScreen({super.key, this.onBack, this.onShopThis});

  @override
  State<CombinedListScreen> createState() => _CombinedListScreenState();
}

class _CombinedListScreenState extends State<CombinedListScreen> with WidgetsBindingObserver {
  bool _isQuickAdding = false;
  bool _keyboardWasOpen = false;
  String? _destinationId;
  final TextEditingController _quickAddController = TextEditingController();
  final FocusNode _quickAddFocus = FocusNode();
  String _quickAddQuery = '';
  Timer? _debounce;
  List<QuickAddSuggestion> _liveSuggestions = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _quickAddController.addListener(_onQueryChanged);
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final bottomInset = WidgetsBinding.instance.platformDispatcher.views.first.viewInsets.bottom;
    if (bottomInset > 0) {
      _keyboardWasOpen = true;
    } else if (bottomInset == 0.0 && _isQuickAdding && _keyboardWasOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isQuickAdding) _closeQuickAdd();
      });
    }
  }

  @override
  void deactivate() {
    context.read<CombinedListProvider>().watch(null, const []);
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _quickAddController.dispose();
    _quickAddFocus.dispose();
    super.dispose();
  }

  List<MacroList> _members(MacroListProvider macro) {
    if (macro.combinedTypeId != shoppingTypeId) return const [];
    return shoppingListsForSelection(macro.lists);
  }

  String? _chosenDestination(List<String> ids, CombinedListProvider combined) {
    if (_destinationId != null && ids.contains(_destinationId)) return _destinationId;
    final preferred = context.read<SettingsProvider>().preferredAddList(shoppingTypeId);
    return combined.destinationId(ids, preferredId: preferred);
  }

  void _onQueryChanged() {
    if (!mounted) return;
    final text = _quickAddController.text;
    if (text == _quickAddQuery) return;
    setState(() => _quickAddQuery = text);
    _debounce?.cancel();
    if (text.trim().length < 3) {
      setState(() => _liveSuggestions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted && _quickAddQuery == text) _rebuildSuggestions(text);
    });
  }

  void _rebuildSuggestions(String text) {
    final macro = context.read<MacroListProvider>();
    final settings = context.read<SettingsProvider>();
    final members = _members(macro);
    final listId = _chosenDestination(
      members.map((list) => list.id).toList(),
      context.read<CombinedListProvider>(),
    );
    setState(() {
      _liveSuggestions = buildQuickAddSuggestions(
        rawQuery: text,
        personal: listId == null
            ? const []
            : suggestionItemsFromList(context.read<CombinedListProvider>().itemsOn(listId)),
        dictionary: DictionaryService.entries,
        overrides: CategoryOverrideStore.instance.current,
        knownStores: settings.getAxis1Groups(shoppingTypeId).map((group) => group.name).toList(),
        shoppingList: true,
      );
    });
  }

  void _startQuickAdd() {
    context.read<ListProvider>().openSwipeItemId.value = null;
    context.read<ListProvider>().rememberCrossListSuggestions(
      context.read<CombinedListProvider>().items.map((row) => row.item),
    );
    setState(() {
      _isQuickAdding = true;
      _keyboardWasOpen = false;
    });
    _quickAddFocus.requestFocus();
  }

  void _closeQuickAdd() {
    setState(() {
      _isQuickAdding = false;
      _keyboardWasOpen = false;
      _quickAddController.clear();
      _quickAddQuery = '';
      _liveSuggestions = [];
      _destinationId = null;
    });
    _quickAddFocus.unfocus();
  }

  String _unitDefault() {
    return context.read<SettingsProvider>().defaultUnitFor(shoppingTypeId);
  }

  void _submitQuickAddFromKeyboard() {
    _commitQuickAdd(null, null, null, null, null, 0, false, true);
  }

  void _commitQuickAdd([
    String? specificName,
    String? category,
    String? store,
    String? unit,
    List<String>? tags,
    double quantity = 0,
    bool categoryManuallyChosen = false,
    bool dismissKeyboard = false,
  ]) {
    final typed = _quickAddQuery.trim();
    final text = specificName ?? typed;
    if (text.isEmpty) {
      _closeQuickAdd();
      return;
    }
    final macro = context.read<MacroListProvider>();
    final members = _members(macro);
    final listId = _chosenDestination(
      members.map((list) => list.id).toList(),
      context.read<CombinedListProvider>(),
    );
    if (macro.combinedTypeId != shoppingTypeId || listId == null) return;

    final settings = context.read<SettingsProvider>();
    final createdId = context.read<CombinedListProvider>().addItem(
          listId: listId,
          title: text,
          tags: tags ?? const [],
          store: store ?? 'Any',
          category: category ?? settings.fallbackAisle,
          quantity: quantity,
          unit: unit ?? _unitDefault(),
          storeNames: settings.getAxis1Groups(shoppingTypeId).map((group) => group.name).toList(),
          fallbackAisle: settings.fallbackAisle,
          categoryManuallyChosen: categoryManuallyChosen,
          overrides: CategoryOverrideStore.instance.current,
          dictionary: DictionaryService.entries,
        );
    if (createdId != null) {
      final offer = proposeStoreOffer(
        rawTitle: typed.isEmpty ? text : typed,
        knownStores: settings.getAxis1Groups(shoppingTypeId).map((group) => group.name).toList(),
        dictionaryKeys: DictionaryService.entries.keys.toSet(),
      );
      if (offer != null) {
        promptForStoreOffer(
          context: context,
          offer: offer,
          onSave: (typedName) {
            if (!mounted) return;
            final groups = settings.getAxis1Groups(shoppingTypeId).map((group) => group.name).toList();
            final name = confirmedStoreName(typedName, groups);
            if (name.isEmpty) return;
            if (!groups.contains(name)) settings.addGroup(shoppingTypeId, name, '', isAxis1: true);
            context.read<CombinedListProvider>().acceptStoreOffer(
              listId: listId,
              itemId: createdId,
              offer: offer,
              storeName: name,
            );
          },
        );
      }
    }
    _quickAddController.clear();
    setState(() => _quickAddQuery = '');
    if (dismissKeyboard) {
      _quickAddFocus.unfocus();
    } else {
      _quickAddFocus.requestFocus();
    }
  }

  Future<void> _openEdit(SourcedListItem row, {required bool full}) async {
    final lists = context.read<ListProvider>();
    lists.clearAllInteractions();
    await lists.loadItems(row.listId);
    if (!mounted) return;
    lists.setFullEditRequest(full);
    lists.setEditItem(row.item.id);
  }

  void _delete(SourcedListItem row) {
    context.read<CombinedListProvider>().deleteItem(row);
    ActionToast.show(
      context,
      '${row.item.title} deleted',
      () => context.read<CombinedListProvider>().restoreDeleted(row.listId, row.item.id),
    );
  }

  void _checkOff(SourcedListItem row) {
    final combined = context.read<CombinedListProvider>();
    if (combined.isCheckingOff(row.listId, row.item.id)) return;
    combined.queueCheckoff(row);
    ActionToast.show(
      context,
      '${row.item.title} checked off',
      () => combined.cancelCheckoff(row.listId, row.item.id),
    );
  }

  void _openRecent() {
    Navigator.push(
      context,
      SlidePageRoute(builder: (_) => const CombinedRecentScreen(), slide: PageSlide.fromRight),
    );
  }

  Widget _recentButton(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: TextButton.icon(
        onPressed: _openRecent,
        icon: Icon(Icons.history_rounded, color: theme.textTheme.bodyMedium?.color),
        label: Text('View Recent Items', style: theme.textTheme.bodyMedium),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final macro = context.watch<MacroListProvider>();
    final settings = context.watch<SettingsProvider>();
    final lists = context.watch<ListProvider>();
    final theme = Theme.of(context);
    final typeId = macro.combinedTypeId;
    context.read<CombinedListProvider>().watch(typeId, macro.lists);
    final combined = context.watch<CombinedListProvider>();

    final title = combinedListTitle(AppListType.shopping.name);
    final members = _members(macro);
    final memberIds = members.map((list) => list.id).toList();
    final destinationId = _chosenDestination(memberIds, combined);
    final destination = members.where((list) => list.id == destinationId).firstOrNull;
    final sections = combinedSections(
      combined.items,
      groupOrder: settings.getAxis2Groups(shoppingTypeId).map((group) => group.name).toList(),
    );

    final geometry = FluidGeometry(MediaQuery.textScalerOf(context).scale(1.0));
    final double pillHeight = geometry.listTitleBarHeight;
    final Color? toolColor = theme.textTheme.titleMedium?.color;
    final double toolWidth = geometry.iconSize + geometry.checkTitleGap;
    final double safeBottom = MediaQuery.of(context).padding.bottom;

    return GestureDetector(
      onTap: () => lists.openSwipeItemId.value = null,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        children: [
          Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: theme.scaffoldBackgroundColor,
            appBar: PageTitleBar(
              title: title,
              implyBack: false,
              listPickerHeader: true,
              plateKey: ListPickerFlightScope.maybeOf(context)?.headerKey,
              leading: _isQuickAdding
                  ? const SizedBox.shrink()
                  : widget.onBack == null
                      ? null
                      : AppBackButton(onPressed: widget.onBack!),
              trailing: !_isQuickAdding && showsShopThis(typeId) && widget.onShopThis != null
                  ? TextButton(
                      onPressed: widget.onShopThis,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryAction,
                        padding: const EdgeInsets.symmetric(horizontal: AppConstants.horizontalPadding / 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Shop this',
                        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primaryAction),
                      ),
                    )
                  : null,
              titleChild: ModeSwitch(
                child: _isQuickAdding
                  ? Row(
                      key: const ValueKey('combinedQuickAddTitle'),
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _quickAddController,
                            focusNode: _quickAddFocus,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submitQuickAddFromKeyboard(),
                            textAlignVertical: TextAlignVertical.center,
                            style: theme.textTheme.titleMedium,
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Add an item...',
                              hintStyle: theme.textTheme.titleMedium?.copyWith(color: theme.hintColor),
                              contentPadding: EdgeInsets.only(left: geometry.horizontalPadding),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Barcode scanner',
                          onPressed: () {},
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints.tightFor(width: toolWidth, height: pillHeight),
                          icon: Icon(Icons.qr_code_scanner_rounded, size: geometry.iconSize, color: toolColor),
                        ),
                        IconButton(
                          tooltip: 'Voice input',
                          onPressed: () {},
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints.tightFor(width: toolWidth, height: pillHeight),
                          icon: Icon(Icons.mic_none_rounded, size: geometry.iconSize, color: toolColor),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(key: ValueKey('combinedListTitle')),
              ),
            ),
            body: Stack(
              children: [
                NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (lists.openSwipeItemId.value != null) {
                      lists.openSwipeItemId.value = null;
                    }
                    if (notification is ScrollUpdateNotification && notification.dragDetails != null && _isQuickAdding) {
                      _closeQuickAdd();
                    }
                    return false;
                  },
                  child: !combined.isReady
                      ? const Center(child: CircularProgressIndicator())
                      : sections.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Nothing active on these lists.',
                                    style: theme.textTheme.bodyMedium,
                                    textAlign: TextAlign.center,
                                  ),
                                  if (combined.hasRecent) _recentButton(theme),
                                ],
                              ),
                            )
                          : ListView(
                              padding: EdgeInsets.only(
                                bottom: safeBottom + AppConstants.listBottomClearance,
                              ),
                              children: [
                                for (final section in sections) ...[
                                  SectionHeader(title: section.title, backgroundColor: Colors.transparent),
                                  for (final row in section.items)
                                    ListItemEntry(
                                      key: ValueKey('combined_${row.listId}_${row.item.id}'),
                                      item: row.item,
                                      sortMode: SortMode.categories,
                                      swipeKey: 'swipe_${row.listId}_${row.item.id}',
                                      swipeItemId: '${row.listId}_${row.item.id}',
                                      sourceListName: row.listName,
                                      isHighlighted: combined.flashKey == '${row.listId}/${row.item.id}',
                                      isEditing: lists.editItemId == row.item.id,
                                      isCheckingOff: combined.isCheckingOff(row.listId, row.item.id),
                                      collapse: combined.checkoffHeight(row.listId, row.item.id),
                                      onCheck: () => _checkOff(row),
                                      onOpen: () {
                                        if (lists.openSwipeItemId.value != null) {
                                          lists.openSwipeItemId.value = null;
                                        } else if (lists.editItemId == row.item.id) {
                                          lists.setFullEditRequest(false);
                                          lists.setEditItem(null);
                                        } else {
                                          _openEdit(row, full: false);
                                        }
                                      },
                                      onToggleSelection: () {},
                                      onEdit: () => _openEdit(row, full: true),
                                      onDelete: () => _delete(row),
                                    ),
                            ],
                            _recentButton(theme),
                          ],
                        ),
                ),
                Positioned.fill(
                  child: ModeSwitch(
                    child: !_isQuickAdding
                        ? const SizedBox.shrink(key: ValueKey('combinedQuickAddClosed'))
                        : Stack(
                            key: const ValueKey('combinedQuickAddOpen'),
                            children: [
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _closeQuickAdd,
                                onPanStart: (_) => _closeQuickAdd(),
                                child: const SizedBox.expand(),
                              ),
                              Positioned(
                    top: 8,
                    left: geometry.horizontalPadding,
                    right: geometry.horizontalPadding,
                    child: AppearSurface(
                      child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (members.length > 1 && destination != null)
                          Material(
                            color: theme.cardColor,
                            elevation: 8,
                            shadowColor: Colors.black.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(geometry.listTitleBarRadius),
                            clipBehavior: Clip.antiAlias,
                            child: PopupMenuButton<String>(
                              initialValue: destination.id,
                              onSelected: (id) {
                                setState(() => _destinationId = id);
                                if (_quickAddQuery.trim().length >= 3) _rebuildSuggestions(_quickAddQuery);
                              },
                              itemBuilder: (context) => [
                                for (final list in members)
                                  PopupMenuItem<String>(
                                    value: list.id,
                                    child: Text(list.name, style: theme.textTheme.titleMedium),
                                  ),
                              ],
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding, vertical: 12),
                                child: Row(
                                  children: [
                                    Icon(Icons.format_list_bulleted_rounded, size: geometry.iconSize, color: toolColor),
                                    SizedBox(width: geometry.interElementGap),
                                    Expanded(
                                      child: Text(
                                        'Adding to ${destination.name}',
                                        style: theme.textTheme.titleMedium,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Icon(Icons.arrow_drop_down, color: toolColor),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (members.length > 1 && destination != null && _quickAddQuery.trim().isNotEmpty)
                          const SizedBox(height: 8),
                        if (_quickAddQuery.trim().isNotEmpty)
                          QuickAddSuggestions(
                            query: _quickAddQuery.trim(),
                            suggestions: _liveSuggestions,
                            geometry: geometry,
                            onCreate: () => _commitQuickAdd(_quickAddQuery.trim(), 'Everything Else', 'Any', _unitDefault()),
                            onSuggestion: (item) => _commitQuickAdd(
                              item.title,
                              item.category,
                              item.store,
                              item.unit,
                              item.tags,
                              item.quantity,
                              item.keepCategory,
                            ),
                          ),
                      ],
                    ),
                    ),
                  ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            right: geometry.horizontalPadding,
            bottom: (lists.editItemId != null || _isQuickAdding)
                ? -100.0
                : safeBottom + AppConstants.listBottomClearance + geometry.horizontalPadding,
            child: Container(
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
                  onTap: _startQuickAdd,
                  child: Icon(Icons.add, color: Colors.white, size: geometry.iconSize * 1.15),
                ),
              ),
            ),
          ),
          const FluidEditSheet(),
        ],
      ),
    );
  }
}
