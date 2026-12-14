// Location: lib/screens/main_screen.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/canonical_aisles.dart';
import '../engine/list_read_path.dart';
import '../engine/list_selection.dart';
import '../engine/quick_add_defaults.dart';
import '../engine/quick_add_merge.dart';
import '../engine/store_offer.dart';
import '../engine/sort_mode_engine.dart';
import '../engine/sticky_header_engine.dart';
import '../models/list_item.dart';
import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/action_toast.dart';
import '../widgets/appear_surface.dart';
import '../widgets/app_back_button.dart';
import '../widgets/list_picker_flight.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/slide_page_route.dart';
import '../widgets/batch_action_bar.dart';
import '../widgets/fluid_edit_sheet.dart';
import '../widgets/list_item_entry.dart';
import '../widgets/main_options_sheet.dart';
import '../widgets/quick_add_suggestions.dart';
import '../widgets/section_header.dart';
import '../widgets/store_offer_prompt.dart';
import '../widgets/shared_avatars.dart';
import '../widgets/sticky_phantom_header.dart';
import 'combined_list_screen.dart';
import 'completed_items_screen.dart';
import 'create_list_screen.dart';
import '../services/category_override_store.dart';
import '../services/dictionary_service.dart';

class MainScreen extends StatefulWidget {
  final VoidCallback? onBackToSelection;
  final VoidCallback? onShopThis;

  const MainScreen({super.key, this.onBackToSelection, this.onShopThis});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  late ScrollController _scrollController;
  final ValueNotifier<PhantomHeaderData> _phantomHeaderState = ValueNotifier(const PhantomHeaderData());

  String? _lastScrolledFlashId;
  int _lastCategoryMoveFollow = 0;
  Timer? _toastTimer;

  bool _isQuickAdding = false;
  bool _keyboardWasOpen = false;
  final TextEditingController _quickAddController = TextEditingController();
  final FocusNode _quickAddFocus = FocusNode();
  String _quickAddQuery = '';

  // NEW: Debouncer variables
  Timer? _debounce;
  List<QuickAddSuggestion> _liveSuggestions = [];

  // FIXED: Mock Dictionary removed completely. We now rely natively on the ListProvider.

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ListProvider>().addListener(_onProviderStateChanged);
      }
    });

    // FIXED: Implementing the 300ms Debouncer and Character Threshold
    _quickAddController.addListener(() {
      if (!mounted) return;
      final text = _quickAddController.text;

      // Prevent redundant triggers if only focus changed
      if (text == _quickAddQuery) return;

      setState(() => _quickAddQuery = text);

      // Cancel the previous timer if the user is still typing
      if (_debounce?.isActive ?? false) _debounce!.cancel();

      // Shield 1: Character Threshold (Don't search for 1 or 2 letters)
      if (text.trim().length < 3) {
        setState(() => _liveSuggestions = []);
        return;
      }

      // Shield 2: Wait 300ms after they stop typing before filtering
      _debounce = Timer(const Duration(milliseconds: 300), () {
        if (mounted && _quickAddQuery == text) {
          final settings = context.read<SettingsProvider>();
          final typeId = context.read<MacroListProvider>().activeList?.typeId;
          final shopping = typeId == shoppingTypeId;
          setState(() {
            _liveSuggestions = buildQuickAddSuggestions(
              rawQuery: text,
              personal: context.read<ListProvider>().personalSuggestionItems(),
              dictionary: shopping ? DictionaryService.entries : const {},
              overrides: shopping ? CategoryOverrideStore.instance.current : const {},
              knownStores: typeId == null
                  ? const []
                  : settings.getAxis1Groups(typeId).map((group) => group.name).toList(),
              shoppingList: shopping,
            );
          });
        }
      });
    });
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final bottomInset = WidgetsBinding.instance.platformDispatcher.views.first.viewInsets.bottom;

    if (bottomInset > 0) {
      _keyboardWasOpen = true;
    } else if (bottomInset == 0.0 && _isQuickAdding && _keyboardWasOpen) {
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _isQuickAdding) {
            _closeQuickAdd();
          }
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final screenWidth = MediaQuery.of(context).size.width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ListProvider>().updateViewportMetrics(screenWidth, textScale);
      }
    });
  }

  void _onProviderStateChanged() {
    if (!mounted) return;
    final provider = context.read<ListProvider>();
    _syncPhantomHeader();

    final follow = provider.categoryMoveFollow;
    final followChanged = follow != _lastCategoryMoveFollow;
    if (provider.flashItemId != null && (provider.flashItemId != _lastScrolledFlashId || followChanged)) {
      _lastScrolledFlashId = provider.flashItemId;
      _lastCategoryMoveFollow = follow;
      if (followChanged) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _scrollFlashIntoView(context.read<ListProvider>());
        });
      } else {
        _scrollFlashIntoView(provider);
      }
    } else if (provider.flashItemId == null) {
      _lastScrolledFlashId = null;
    }
  }

  void _scrollFlashIntoView(ListProvider provider) {
    final flashId = provider.flashItemId;
    if (flashId == null || !_scrollController.hasClients) return;
    final targetOffset = provider.getOffsetForItem(flashId);
    if (targetOffset == null) return;

    final maxScroll = _scrollController.position.maxScrollExtent;
    // The list top padding shifts the scroll view. The header height docks the
    // row flush under the sticky header.
    final exactScrollTarget = targetOffset + AppConstants.listTopPadding - AppConstants.headerHeight;
    _scrollController.animateTo(
      exactScrollTarget.clamp(0.0, maxScroll),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _toastTimer?.cancel();
    _debounce?.cancel(); // NEW: Cancel debouncer on dispose
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _phantomHeaderState.dispose();
    _quickAddController.dispose();
    _quickAddFocus.dispose();
    super.dispose();
  }

  void _onScroll() => _syncPhantomHeader();

  void _syncPhantomHeader() {
    if (!mounted || !_scrollController.hasClients) return;

    final provider = context.read<ListProvider>();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final newHeaderData = StickyHeaderEngine.calculatePhantomHeader(
      _scrollController.offset,
      provider.cumulativeYOffsets,
      provider.displayList,
      textScaleFactor: textScale,
    );

    if (_phantomHeaderState.value.title != newHeaderData.title ||
        _phantomHeaderState.value.yOffset != newHeaderData.yOffset) {
      _phantomHeaderState.value = newHeaderData;
    }
  }

  void _startQuickAdd() {
    context.read<ListProvider>().loadCrossListSuggestions(
      context.read<MacroListProvider>().lists,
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
      _liveSuggestions = []; // NEW: Clear the suggestions
    });
    _quickAddFocus.unfocus();

    void forceHeaderSync() {
      if (mounted && _scrollController.hasClients) {
        _onScroll();
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => forceHeaderSync());
    Future.delayed(const Duration(milliseconds: 100), forceHeaderSync);
    Future.delayed(const Duration(milliseconds: 250), forceHeaderSync);
    Future.delayed(const Duration(milliseconds: 450), forceHeaderSync);
  }

  String _unitDefault() {
    final typeId = context.read<MacroListProvider>().activeList?.typeId;
    if (typeId == null) return unsaidUnit;
    return context.read<SettingsProvider>().defaultUnitFor(typeId);
  }

  // FIXED: Now also accepts the unit parameter to fully reconstruct items from the dictionary
  void _promptForStore(String typeId, String itemId, StoreOffer offer) {
    promptForStoreOffer(
      context: context,
      offer: offer,
      onSave: (typedName) {
        if (!mounted) return;
        final settings = context.read<SettingsProvider>();
        final groups = settings.getAxis1Groups(typeId).map((group) => group.name).toList();
        final name = confirmedStoreName(typedName, groups);
        if (name.isEmpty) return;
        if (!groups.contains(name)) settings.addGroup(typeId, name, '', isAxis1: true);
        context.read<ListProvider>().acceptStoreOffer(id: itemId, offer: offer, storeName: name);
      },
    );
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
    if (text.isNotEmpty) {
      final settings = context.read<SettingsProvider>();
      final list = context.read<MacroListProvider>().activeList;
      final typeId = list?.typeId;
      final storeNames = typeId == null
          ? const <String>[]
          : settings.getAxis1Groups(typeId).map((group) => group.name).toList();
      final createdId = context.read<ListProvider>().addItem(
          text,
          tags ?? const [],
          store ?? 'Any',
          category ?? settings.fallbackAisle,
          quantity,
          unit ?? _unitDefault(),
          listTypeId: typeId,
          storeNames: storeNames,
          fallbackAisle: settings.fallbackAisle,
          categoryManuallyChosen: categoryManuallyChosen,
      );
      if (typeId != null && typeId == shoppingTypeId && createdId != null) {
        final listType = typeId;
        final itemId = createdId;
        final offer = proposeStoreOffer(
          rawTitle: typed.isEmpty ? text : typed,
          knownStores: storeNames,
          dictionaryKeys: DictionaryService.entries.keys.toSet(),
        );
        if (offer != null) _promptForStore(listType, itemId, offer);
      }
      _quickAddController.clear();
      setState(() => _quickAddQuery = '');
      if (dismissKeyboard) {
        _quickAddFocus.unfocus();
      } else {
        _quickAddFocus.requestFocus();
      }
    } else {
      _closeQuickAdd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final macroProvider = context.watch<MacroListProvider>();

    if (!macroProvider.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (needsStarterShoppingList(macroProvider.lists)) {
      return const CreateListScreen(isFirstLaunch: true);
    }

    if (macroProvider.combinedTypeId != null) {
      final lists = context.read<ListProvider>();
      if (!keepOpenListListener(
        allShoppingOpen: true,
        editing: lists.editItemId != null,
      )) {
        lists.releaseOpenList();
      }
      return CombinedListScreen(onBack: widget.onBackToSelection, onShopThis: widget.onShopThis);
    }

    final activeId = macroProvider.activeListId!;
    final openList = macroProvider.activeList;
    context.read<ListProvider>().loadItems(activeId);
    if (openList != null) {
      context.read<ListProvider>().noteStoredCounts(
        active: openList.activeItemCount,
        total: openList.totalItemCount,
      );
    }

    final listProvider = context.watch<ListProvider>();
    final settings = context.watch<SettingsProvider>();
    final activeList = macroProvider.activeList;
    if (settings.isInitialized) {
      final typeId = activeList?.typeId ?? 'sys_shopping';
      listProvider.stageGroupOrder(
        settings.getAxis1Groups(typeId).map((group) => group.name).toList(),
        settings.getAxis2Groups(typeId).map((group) => group.name).toList(),
      );
      listProvider.applySort(settings.sortForOpenList(activeId));
    }
    final displayList = listProvider.displayList;
    final theme = Theme.of(context);
    final double safeBottomPadding = MediaQuery.of(context).padding.bottom;

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final geometry = FluidGeometry(textScale);

    final double pillHeight = geometry.listTitleBarHeight;
    final double titleSideSlot = geometry.iconSize + (geometry.interElementGap * 2);
    final Color? quickAddToolColor = theme.textTheme.titleMedium?.color;
    final double quickAddToolWidth = geometry.iconSize + geometry.checkTitleGap;

    return GestureDetector(
      onTap: () {
        if (listProvider.openSwipeItemId.value != null) {
          listProvider.openSwipeItemId.value = null;
        }
      },
      behavior: HitTestBehavior.translucent,
      child: Stack(
        children: [
          Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: theme.scaffoldBackgroundColor,
            appBar: ModeTitleBar(
              child: listProvider.isBatchModeActive
                ? PageTitleBar(
              key: const ValueKey('batchTitle'),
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
                      final allVisibleIds = displayList.whereType<ListItem>().map((e) => e.id).toList();
                      listProvider.selectAll(allVisibleIds);
                    },
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, color: theme.textTheme.titleMedium?.color),
                    onSelected: (String value) {
                      if (value == 'delete') {
                        listProvider.deleteSelectedItems();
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
                : AppBar(
              key: const ValueKey('listTitle'),
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false,
              leadingWidth: _isQuickAdding ? 0 : titleSideSlot,
              leading: _isQuickAdding
                  ? const SizedBox.shrink()
                  : widget.onBackToSelection == null
                      ? SizedBox(width: titleSideSlot)
                      : AppBackButton(
                          onPressed: widget.onBackToSelection!,
                          slotWidth: titleSideSlot,
                        ),
              titleSpacing: 0,
              title: TitlePlate(
                key: ListPickerFlightScope.maybeOf(context)?.headerKey,
                listPickerHeader: true,
                child: ModeSwitch(
                  child: _isQuickAdding
                    ? Row(
                      key: const ValueKey('quickAddTitle'),
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _quickAddController,
                            focusNode: _quickAddFocus,
                            textAlign: TextAlign.left,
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
                          constraints: BoxConstraints.tightFor(width: quickAddToolWidth, height: pillHeight),
                          icon: Icon(Icons.qr_code_scanner_rounded, size: geometry.iconSize, color: quickAddToolColor),
                        ),
                        IconButton(
                          tooltip: 'Voice input',
                          onPressed: () {},
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints.tightFor(width: quickAddToolWidth, height: pillHeight),
                          icon: Icon(Icons.mic_none_rounded, size: geometry.iconSize, color: quickAddToolColor),
                        ),
                      ],
                    )
                    : GestureDetector(
                  key: const ValueKey('listNameTitle'),
                  onTap: _startQuickAdd,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    alignment: Alignment.center,
                    padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding),
                    child: Text(
                      activeList?.name ?? 'Listicle',
                      style: theme.textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                ),
              ),
              centerTitle: false,
              actions: [
                if (!_isQuickAdding)
                  IconButton(
                    icon: Icon(Icons.more_vert_rounded, size: geometry.iconSize, color: theme.textTheme.titleMedium?.color),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints.tightFor(width: titleSideSlot, height: kToolbarHeight),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        sheetAnimationStyle: sheetMotion,
                        builder: (ctx) => const MainOptionsSheet(),
                      );
                    },
                  ),
              ],
            ),
            ),
            body: Stack(
              children: [
                displayList.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'All caught up!\nTap + to add your first item.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (listProvider.checkedDisplayList.isNotEmpty) ...[
                        SizedBox(height: geometry.baseCardHeight),
                        TextButton.icon(
                          onPressed: () => Navigator.push(context, SlidePageRoute(builder: (_) => const CompletedItemsScreen(), slide: PageSlide.fromRight)),
                          icon: Icon(Icons.history_rounded, color: theme.textTheme.bodyMedium?.color),
                          label: Text('View Recent Items', style: theme.textTheme.bodyMedium),
                        ),
                      ],
                      // NEW: Inject the shared notation if list is empty but shared
                      if (activeList != null && activeList.editors.length > 1)
                        SharedListNotation(
                          profiles: activeList.editorProfiles,
                          currentUserId: AuthService.currentUserId ?? '',
                          ownerId: activeList.ownerId, // NEW: Passing the list owner
                        ),
                    ],
                  ),
                )
                    : NotificationListener<ScrollNotification>(
                  onNotification: (ScrollNotification notification) {
                    if (listProvider.openSwipeItemId.value != null) {
                      listProvider.openSwipeItemId.value = null;
                    }

                    if (notification is ScrollUpdateNotification && notification.dragDetails != null) {
                      if (_isQuickAdding) {
                        _closeQuickAdd();
                      }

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
                      ReorderableListView.builder(
                        scrollController: _scrollController,
                        padding: EdgeInsets.only(
                            top: AppConstants.listTopPadding,
                            bottom: listProvider.isBatchModeActive
                                ? AppConstants.batchModeBottomClearance
                                : safeBottomPadding + AppConstants.listBottomClearance
                        ),
                        itemCount: displayList.length,
                        buildDefaultDragHandles: false,

                        footer: Column(
                          key: const ValueKey('completed_footer'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isQuickAdding)
                              SizedBox(height: MediaQuery.of(context).size.height),
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: geometry.baseCardHeight / 2),
                              child: TextButton.icon(
                                onPressed: () => Navigator.push(context, SlidePageRoute(builder: (_) => const CompletedItemsScreen(), slide: PageSlide.fromRight)),
                                icon: Icon(Icons.history_rounded, color: theme.textTheme.bodyMedium?.color),
                                label: Text('View Recent Items', style: theme.textTheme.bodyMedium),
                              ),
                            ),
                            // NEW: Inject the shared notation at the bottom of the list
                            if (activeList != null && activeList.editors.length > 1)
                              SharedListNotation(
                                profiles: activeList.editorProfiles,
                                currentUserId: AuthService.currentUserId ?? '',
                                ownerId: activeList.ownerId, // NEW: Passing the list owner
                              ),
                          ],
                        ),

                        onReorderItem: (oldIndex, newIndex) {
                          context.read<ListProvider>().executeNativeReorder(oldIndex, newIndex);
                        },
                        proxyDecorator: (child, index, animation) {
                          return Material(color: Colors.transparent, elevation: 8.0, shadowColor: Colors.black45, child: child);
                        },
                        itemBuilder: (context, index) {
                          final item = displayList[index];

                          if (item is String) {
                            return Container(
                              key: ValueKey('header_$item'),
                              child: SectionHeader(
                                title: item,
                                compact: listProvider.sectionIsCompact(item),
                                onCompactToggle: () => listProvider.toggleSectionCompact(item),
                              ),
                            );
                          }

                          if (item is ListItem) {
                            final canDrag = listProvider.currentSortMode != SortMode.az && listProvider.currentSortMode != SortMode.za;
                            return ListItemEntry(
                              key: ValueKey('drag_${item.id}'),
                              item: item,
                              dragIndex: index,
                              canDrag: canDrag,
                              swipeKey: 'swipe_${item.id}',
                              sortMode: listProvider.currentSortMode,
                              isHighlighted: listProvider.flashItemId == item.id,
                              highlightToken: listProvider.categoryMoveFollow,
                              isBatchMode: listProvider.isBatchModeActive,
                              isSelected: listProvider.selectedItemIds.contains(item.id),
                              isEditing: listProvider.editItemId == item.id,
                              pillReveal: listProvider.revealForItem(item.id),
                              isCheckingOff: listProvider.isCheckingOff(item.id),
                              collapse: listProvider.checkoffCue.heightFactor(item.id),
                              onCheck: () {
                                if (listProvider.isCheckingOff(item.id)) return;
                                listProvider.queueOpenListCheckoff([item.id]);
                                ActionToast.show(context, '${item.title} checked off', () => listProvider.cancelCheckoff([item.id]));
                              },
                              onOpen: () {
                                if (listProvider.openSwipeItemId.value != null) {
                                  listProvider.openSwipeItemId.value = null;
                                } else if (listProvider.isBatchModeActive) {
                                  context.read<ListProvider>().toggleSelection(item.id);
                                } else if (listProvider.editItemId == item.id) {
                                  context.read<ListProvider>().setFullEditRequest(false);
                                  context.read<ListProvider>().setEditItem(null);
                                } else {
                                  context.read<ListProvider>().setFullEditRequest(false);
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
                                final id = listProvider.deleteItem(item.id);
                                ActionToast.show(context, '${item.title} deleted', () => listProvider.restoreItems([id]));
                              },
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                      StickyPhantomHeader(
                        state: _phantomHeaderState,
                        compactFor: listProvider.sectionIsCompact,
                        onSectionCompactToggle: listProvider.toggleSectionCompact,
                      ),
                    ],
                  ),
                ),

                Positioned.fill(
                  child: ModeSwitch(
                    child: !_isQuickAdding
                        ? const SizedBox.shrink(key: ValueKey('quickAddClosed'))
                        : Stack(
                            key: const ValueKey('quickAddOpen'),
                            children: [
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _closeQuickAdd,
                                onPanStart: (_) => _closeQuickAdd(),
                                child: const SizedBox.expand(),
                              ),
                              if (_quickAddQuery.trim().isNotEmpty)
                                Positioned(
                                  top: 8.0,
                                  left: geometry.horizontalPadding,
                                  right: geometry.horizontalPadding,
                                  child: AppearSurface(
                                    child: QuickAddSuggestions(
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
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),

                const BatchActionBar(),

                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  right: geometry.horizontalPadding,
                  bottom: (listProvider.isBatchModeActive || listProvider.editItemId != null || _isQuickAdding)
                      ? -100.0
                      : safeBottomPadding + AppConstants.listBottomClearance + geometry.horizontalPadding,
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
              ],
            ),
          ),
          const FluidEditSheet(),
        ],
      ),
    );
  }
}