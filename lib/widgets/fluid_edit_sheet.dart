// Location: lib/widgets/fluid_edit_sheet.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/combined_list_provider.dart';
import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/shopping_provider.dart';
import '../engine/canonical_aisles.dart';
import '../engine/completion_history.dart';
import '../engine/edit_sheet_drag.dart';
import '../engine/quantity_format.dart';
import '../engine/shopping_resolution.dart';
import '../engine/store_brands.dart';
import '../engine/edit_choice_engine.dart';
import '../models/list_item.dart';
import '../services/category_override_store.dart';
import '../services/dictionary_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../screens/axis_selector_screen.dart';
import 'action_toast.dart';
import 'slide_page_route.dart';
import 'edit_sheet_controls.dart';

class FluidEditSheet extends StatefulWidget {
  const FluidEditSheet({super.key});

  @override
  State<FluidEditSheet> createState() => _FluidEditSheetState();
}

class _FluidEditSheetState extends State<FluidEditSheet> {
  bool _sheetOpen = false;
  bool _sheetEntranceScheduled = false;
  ListItem? _originalItem;
  ListItem? _draftItem;

  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFocus = FocusNode();

  final TextEditingController _quantityController = TextEditingController();
  final FocusNode _quantityFocus = FocusNode();

  final TextEditingController _unitController = TextEditingController();
  final FocusNode _unitFocus = FocusNode();

  final TextEditingController _tagInputController = TextEditingController();
  final FocusNode _tagFocus = FocusNode();
  final TextEditingController _tagEditController = TextEditingController();

  bool _isFullScreen = false;
  double _dragHeightDelta = 0.0;
  String? _flashingChipLabel;
  String? _editingTag;
  bool _tagEditArmed = false;
  String _choiceKey = '';
  String _storeAnchor = '';
  String _categoryAnchor = '';
  List<String> _storeLabels = [];
  List<String> _categoryLabels = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lists = context.read<ListProvider>();
      final macro = context.read<MacroListProvider>();
      if (macro.combinedTypeId != null) {
        lists.rememberCrossListSuggestions(
          context.read<CombinedListProvider>().items.map((row) => row.item),
        );
      } else {
        lists.loadCrossListSuggestions(macro.lists);
      }
    });

    _nameController.addListener(() {
      if (_nameController.text.isEmpty && _originalItem != null) {
        _nameController.value = TextEditingValue(
          text: _originalItem!.title,
          selection: TextSelection(baseOffset: 0, extentOffset: _originalItem!.title.length),
        );
      } else if (_draftItem != null && _draftItem!.title != _nameController.text) {
        setState(() => _draftItem = _draftItem!.copyWith(title: _nameController.text));
      }
    });

    _quantityController.addListener(() {
      if (_draftItem == null) return;
      final val = double.tryParse(_quantityController.text) ?? 0;
      if (val != _draftItem!.quantity) {
        setState(() => _draftItem = _draftItem!.copyWith(quantity: val));
      }
    });

    _unitController.addListener(() {
      if (_draftItem != null && _draftItem!.unit != _unitController.text) {
        setState(() => _draftItem = _draftItem!.copyWith(unit: _unitController.text));
      }
    });

    _unitFocus.addListener(() {
      if (mounted) setState(() {});
    });

    _tagFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.dispose();
    _quantityController.dispose();
    _quantityFocus.dispose();
    _unitController.dispose();
    _unitFocus.dispose();
    _tagInputController.dispose();
    _tagFocus.dispose();
    _tagEditController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.watch<ListProvider>();
    final trip = context.watch<ShoppingProvider>();
    _syncDraftWithProvider(provider, trip.shoppingModeItems);
  }

  void _syncDraftWithProvider(ListProvider provider, List<ListItem> shoppingItems) {
    if (provider.editItemId != null) {
      if (_originalItem == null || _originalItem!.id != provider.editItemId) {
        final item = _findItem(provider, shoppingItems, provider.editItemId!);
        if (item != null) {
          _originalItem = item;
          _draftItem = item.copyWith();
          _nameController.text = item.title;

          _quantityController.text = item.quantity > 0 ? formatQuantity(item.quantity) : '';
          _unitController.text = item.unit;

          _isFullScreen = provider.isFullEditRequested;
          _dragHeightDelta = 0.0;
          _editingTag = null;
          _choiceKey = '';
          _storeAnchor = _realAxis(item.type) ? item.type : '';
          _categoryAnchor = _realAxis(item.category) ? item.category : '';
          _storeLabels = [];
          _categoryLabels = [];
        }
      } else if (provider.isFullEditRequested && !_isFullScreen) {
        _isFullScreen = true;
      }
      if (!_sheetOpen) _scheduleSheetOpen();
    } else if (_originalItem != null) {
      _sheetOpen = false;
      _isFullScreen = false;
      _dragHeightDelta = 0.0;

      Future.delayed(pageSlideDuration, () {
        if (mounted && provider.editItemId == null) {
          setState(() {
            _originalItem = null;
            _draftItem = null;
            _nameController.clear();
            _quantityController.clear();
            _unitController.clear();
            _tagInputController.clear();
            _editingTag = null;
            _choiceKey = '';
            _storeAnchor = '';
            _categoryAnchor = '';
            _storeLabels = [];
            _categoryLabels = [];
          });
        }
      });
    }
  }

  void _scheduleSheetOpen() {
    if (_sheetEntranceScheduled) return;
    _sheetEntranceScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sheetEntranceScheduled = false;
      if (!mounted) return;
      if (context.read<ListProvider>().editItemId == null || _draftItem == null) return;
      if (_sheetOpen) return;
      setState(() => _sheetOpen = true);
    });
  }

  ListItem? _findItem(ListProvider provider, List<ListItem> shoppingItems, String id) {
    int index = provider.displayList.indexWhere((i) => i is ListItem && i.id == id);
    if (index != -1) return provider.displayList[index] as ListItem;

    final stored = provider.itemById(id);
    if (stored != null) return stored;

    index = shoppingItems.indexWhere((i) => i.id == id);
    if (index != -1) return shoppingItems[index];

    return null;
  }

  bool get _hasModifications {
    if (_originalItem == null || _draftItem == null) return false;
    if (_originalItem!.title != _draftItem!.title) return true;
    if (_originalItem!.quantity != _draftItem!.quantity) return true;
    if (_originalItem!.unit != _draftItem!.unit) return true;
    if (_originalItem!.category != _draftItem!.category) return true;
    if (_originalItem!.type != _draftItem!.type) return true;

    if (_tagInputController.text.trim().isNotEmpty) return true;

    final origTags = List<String>.from(_originalItem!.attributeRows)..sort();
    final draftTags = List<String>.from(_draftItem!.attributeRows)..sort();
    return origTags.join(',') != draftTags.join(',');
  }

  void _saveAndClose() {
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      _pendingEdit()?.write(context);
    } finally {
      _closeSheet();
    }
  }

  void _discardAndClose() {
    FocusManager.instance.primaryFocus?.unfocus();
    _closeSheet();
  }

  /// A swipe down is not Done. The draft stays off the item, and Save on the
  /// toast writes the draft that was on the sheet.
  void _closeWithoutSaving() {
    _PendingEdit? pending;
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      pending = _pendingEdit();
    } finally {
      _closeSheet();
    }
    final edit = pending;
    if (edit == null || !mounted) return;
    ActionToast.show(
      context,
      'Changes not saved',
      () {
        if (!mounted) return;
        edit.write(context);
      },
      actionLabel: 'Save',
    );
  }

  void _closeSheet() {
    context.read<ListProvider>().setFullEditRequest(false);
    context.read<ListProvider>().setEditItem(null);
  }

  _PendingEdit? _pendingEdit() {
    final original = _originalItem;
    final draft = _draftItem;
    if (original == null || draft == null) return null;

    var tags = List<String>.from(draft.attributeRows);
    if (_editingTag != null) {
      tags = EditChoiceEngine.replaceTag(tags, _editingTag!, _tagEditController.text);
    }
    final typed = _tagInputController.text.trim().toLowerCase();
    if (typed.isNotEmpty && !tags.contains(typed)) {
      tags = [...tags, typed];
    }

    final title = draft.title.trim().isEmpty ? original.title : draft.title.trim();
    final tagsChanged = !_sameTagSet(original.attributeRows, tags);
    final changed = title != original.title ||
        draft.quantity != original.quantity ||
        draft.unit != original.unit ||
        draft.category != original.category ||
        draft.type != original.type ||
        tagsChanged;
    if (!changed) return null;

    final settings = context.read<SettingsProvider>();
    final macro = context.read<MacroListProvider>();
    final typeId = macro.combinedTypeId ?? macro.activeList?.typeId;
    return _PendingEdit(
      id: original.id,
      title: title,
      tags: tags,
      type: draft.type,
      category: draft.category,
      quantity: draft.quantity,
      unit: draft.unit,
      listTypeId: typeId,
      storeNames: typeId == null
          ? const []
          : settings.getAxis1Groups(typeId).map((group) => group.name).toList(),
      fallbackAisle: settings.fallbackAisle,
      categoryManuallyChosen: original.category != draft.category,
      storeManuallyChosen: original.type != draft.type,
    );
  }

  bool _sameTagSet(List<String> left, List<String> right) {
    final a = List<String>.from(left)..sort();
    final b = List<String>.from(right)..sort();
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragHeightDelta -= details.delta.dy;
    });
  }

  void _handleVerticalDragEnd(DragEndDetails details, double minHeight, double maxHeight, double screenHeight) {
    final velocity = details.primaryVelocity ?? 0.0;
    final currentHeight = (_isFullScreen ? maxHeight : minHeight) + _dragHeightDelta;
    final startedFullScreen = _isFullScreen;
    final result = resolveEditSheetDrag(
      velocity: velocity,
      startedFullScreen: startedFullScreen,
      currentHeight: currentHeight,
      minHeight: minHeight,
      maxHeight: maxHeight,
      screenHeight: screenHeight,
    );
    if (result == EditSheetDrag.dismiss) {
      setState(() => _dragHeightDelta = 0.0);
      _closeWithoutSaving();
      return;
    }
    setState(() {
      _dragHeightDelta = 0.0;
      _isFullScreen = result == EditSheetDrag.expand || startedFullScreen;
    });
  }

  void _openAxisSelector(bool isAxis1, String typeId, List<String> choices) async {
    final result = await Navigator.push<String>(
      context,
      SlidePageRoute(
        slide: PageSlide.fromBottom,
        builder: (_) => AxisSelectorScreen(
          isAxis1: isAxis1,
          typeId: typeId,
          selected: isAxis1 ? _draftItem!.type : _draftItem!.category,
          choices: choices,
        ),
      ),
    );

    if (result != null && result.trim().isNotEmpty && mounted) {
      final value = result.trim();
      setState(() {
        if (isAxis1) {
          _draftItem = _draftItem!.copyWith(type: value);
          _storeAnchor = value;
          _storeLabels = EditChoiceEngine.revealChoice(value: value, labels: _storeLabels);
        } else {
          _draftItem = _draftItem!.copyWith(category: value);
          _categoryAnchor = value;
          _categoryLabels = EditChoiceEngine.revealChoice(value: value, labels: _categoryLabels);
        }
        _flashingChipLabel = value;
      });

      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _flashingChipLabel = null);
      });
    }
  }

  List<String> _getPopularList(ListProvider provider, List<ListItem> shoppingItems, String propertyType, List<String> baseSettings) {
    final dict = provider.searchSmartDictionary('');
    final dictValues = dict.map((item) => propertyType == 'store' ? item.store : item.category);
    final activeItems = [...provider.displayList, ...shoppingItems];
    final itemValues = activeItems.whereType<ListItem>().map((item) => propertyType == 'store' ? item.type : item.category);
    final historyValues = provider.checkedDisplayList
        .whereType<CheckedHistoryEntry>()
        .map((entry) => propertyType == 'store' ? entry.item.type : entry.item.category);
    return EditChoiceEngine.appendUnique(
      EditChoiceEngine.appendUnique(baseSettings, dictValues, excluded: EditChoiceEngine.placeholders),
      [...itemValues, ...historyValues],
      excluded: EditChoiceEngine.placeholders,
    );
  }

  List<String> _getPopularTags(ListProvider provider) {
    final dict = provider.searchSmartDictionary('');
    return EditChoiceEngine.popularTags(
      dictionaryTags: dict.expand((item) => item.tags),
      itemTags: provider.displayList.whereType<ListItem>().expand((item) => item.attributeRows),
    );
  }

  bool _realAxis(String value) {
    final clean = value.trim().toLowerCase();
    return clean.isNotEmpty && clean != 'any' && clean != 'everything else';
  }

  List<AxisUse> _axisUses(ListProvider provider, List<ListItem> shoppingItems, bool store) {
    final uses = <AxisUse>[];
    final seenItems = <String>{};
    for (final entry in provider.checkedDisplayList.whereType<CheckedHistoryEntry>()) {
      final events = entry.item.completionLog.isEmpty ? [entry.event] : entry.item.completionLog;
      for (final event in events) {
        uses.add(AxisUse(
          title: event.title,
          label: store ? event.type : event.category,
          checkedOff: true,
        ));
      }
      seenItems.add(entry.item.id);
    }
    for (final item in [...provider.displayList.whereType<ListItem>(), ...shoppingItems]) {
      if (!seenItems.add(item.id)) continue;
      uses.add(AxisUse(
        title: item.title,
        label: store ? item.type : item.category,
      ));
    }
    return uses;
  }

  List<String> _getPopularUnits(ListProvider provider) {
    final dict = provider.searchSmartDictionary('');
    return EditChoiceEngine.units(dict.map((item) => item.unit));
  }

  Widget _sectionTitle(ThemeData theme, String label, {VoidCallback? onTap}) {
    final row = Padding(
      padding: const EdgeInsets.only(left: AppConstants.editSheetFieldPadding, top: 4.0, bottom: 4.0),
      child: Row(
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          if (onTap != null) ...[
            const Spacer(),
            Icon(Icons.chevron_right, color: theme.hintColor, size: AppConstants.titleFontSize + 6),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: row,
    );
  }

  Widget _axisPillRow({
    required String rowKey,
    required List<String> labels,
    required String selected,
    required ValueChanged<String> onSelected,
    required VoidCallback onViewAll,
  }) {
    return SingleChildScrollView(
      key: ValueKey('$rowKey-${labels.join('|')}'),
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: AppConstants.editSheetFieldPadding),
      child: Row(
        children: [
          for (final label in labels)
            Padding(
              padding: const EdgeInsets.only(right: AppConstants.editChipSpacing),
              child: EditChoiceChip(
                label: label,
                isSelected: selected.toLowerCase() == label.toLowerCase(),
                isFlashing: _flashingChipLabel == label,
                onTap: () => onSelected(label),
              ),
            ),
          EditChoiceChip(
            label: EditChoiceEngine.viewAllLabel,
            isSelected: false,
            isAction: true,
            onTap: onViewAll,
          ),
        ],
      ),
    );
  }

  void _addTag(String tag) {
    final clean = tag.trim().toLowerCase();
    if (clean.isNotEmpty && !_draftItem!.attributeRows.contains(clean)) {
      setState(() {
        _draftItem = _draftItem!.copyWith(attributeRows: [..._draftItem!.attributeRows, clean]);
        _tagInputController.clear();
      });
      _tagFocus.requestFocus();
    }
  }

  void _beginTagEdit(String tag) {
    _tagEditArmed = false;
    setState(() {
      _editingTag = tag;
      _tagEditController.text = tag;
      _tagEditController.selection = TextSelection(baseOffset: 0, extentOffset: tag.length);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tagEditArmed = true;
    });
  }

  void _commitTagEdit(String value) {
    final original = _editingTag;
    if (!mounted || original == null || _draftItem == null) return;
    setState(() {
      _draftItem = _draftItem!.copyWith(
        attributeRows: EditChoiceEngine.replaceTag(_draftItem!.attributeRows, original, value),
      );
      _editingTag = null;
    });
  }

  Widget _tagEditor(ThemeData theme) {
    return SizedBox(
      width: 148,
      child: TextField(
        controller: _tagEditController,
        autofocus: true,
        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primaryAction, fontWeight: FontWeight.w600),
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          filled: true,
          fillColor: theme.cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.editFieldRadius),
            borderSide: BorderSide(color: theme.dividerColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.editFieldRadius),
            borderSide: const BorderSide(color: AppColors.primaryAction, width: 2),
          ),
        ),
        onSubmitted: _commitTagEdit,
        onTapOutside: (_) {
          if (_tagEditArmed) _commitTagEdit(_tagEditController.text);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ListProvider>();
    if (_draftItem == null) return const SizedBox.shrink();
    final shoppingItems = context.watch<ShoppingProvider>().shoppingModeItems;

    final isVisible = _sheetOpen && provider.editItemId != null;
    final screenHeight = MediaQuery.of(context).size.height;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    if (keyboardHeight > 0 && !_isFullScreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => _isFullScreen = true));
    }

    final double minHeight = AppConstants.editSheetMinBodyHeight + safeBottom;
    final double maxHeight = screenHeight * AppConstants.editSheetMaxHeightFraction;

    final double baseHeight = _isFullScreen ? maxHeight : minHeight;
    final double targetHeight = (baseHeight + _dragHeightDelta).clamp(0.0, maxHeight);

    final theme = Theme.of(context);
    final geometry = FluidGeometry(MediaQuery.textScalerOf(context).scale(1.0));
    final textInset = geometry.horizontalPadding;
    final chromeInset = (textInset - AppConstants.editSheetFieldPadding).clamp(0.0, textInset);
    final fieldRadius = BorderRadius.circular(AppConstants.editFieldRadius);
    final actionStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 8),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    final macroProvider = context.watch<MacroListProvider>();
    final settings = context.watch<SettingsProvider>();
    final typeId = macroProvider.combinedTypeId ?? macroProvider.activeList?.typeId ?? 'sys_shopping';

    String axis1Label = 'Store';
    String axis2Label = 'Category';
    List<String> axis1Base = [];
    List<String> axis2Base = [];

    try {
      final appType = settings.getTypeById(typeId);
      axis1Label = appType.axis1Label;
      axis2Label = appType.axis2Label;
      axis1Base = settings.getAxis1Groups(typeId).map((g) => g.name).where((n) => n != 'Any' && n != 'Everything Else').toList();
      axis2Base = settings.getAxis2Groups(typeId).map((g) => g.name).where((n) => n != 'Any' && n != 'Everything Else').toList();
    } catch (_) {}

    final rawCategories = _getPopularList(provider, shoppingItems, 'category', axis2Base);
    final storeBase = typeId == shoppingTypeId ? StoreBrands.merge(axis1Base) : axis1Base;
    final rawStores = _getPopularList(provider, shoppingItems, 'store', storeBase);
    final shopping = typeId == shoppingTypeId;
    final choiceKey = '${_draftItem!.id}|${_draftItem!.title}';
    final List<String> displayStores;
    final List<String> displayCategories;
    if (_choiceKey == choiceKey) {
      displayStores = _storeLabels;
      displayCategories = _categoryLabels;
    } else {
      final storeAnchor = _realAxis(_draftItem!.type) ? _draftItem!.type : _storeAnchor;
      final categoryAnchor = _realAxis(_draftItem!.category) ? _draftItem!.category : _categoryAnchor;
      displayStores = EditChoiceEngine.choiceRow(
        anchor: storeAnchor,
        title: _draftItem!.title,
        keywordLabels: EditChoiceEngine.labelsInTitle(_draftItem!.title, storeBase),
        uses: _axisUses(provider, shoppingItems, true),
        preferred: storeBase,
      );
      displayCategories = EditChoiceEngine.choiceRow(
        anchor: categoryAnchor,
        title: _draftItem!.title,
        keywordLabels: shopping
            ? applicableAisles(
                title: _draftItem!.title,
                dictionary: DictionaryService.entries,
                overrides: CategoryOverrideStore.instance.current,
              )
            : EditChoiceEngine.labelsInTitle(_draftItem!.title, axis2Base),
        uses: _axisUses(provider, shoppingItems, false),
        preferred: axis2Base,
      );
      final itemId = _draftItem!.id;
      final title = _draftItem!.title;
      final nextStores = displayStores;
      final nextCategories = displayCategories;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _draftItem?.id != itemId || _draftItem?.title != title) return;
        if (_choiceKey == choiceKey) return;
        setState(() {
          _choiceKey = choiceKey;
          _storeLabels = nextStores;
          _categoryLabels = nextCategories;
          _storeAnchor = storeAnchor;
          _categoryAnchor = categoryAnchor;
        });
      });
    }

    final allUnits = _getPopularUnits(provider);
    final allPopularTags = _getPopularTags(provider);
    final suggestedTags = allPopularTags.where((t) => !_draftItem!.attributeRows.contains(t)).toList();

    final hasTags = _draftItem!.attributeRows.isNotEmpty;
    final showTagHint = !hasTags && !_tagFocus.hasFocus;

    return Positioned.fill(
      child: Stack(
        children: [

          IgnorePointer(
            ignoring: !isVisible,
            child: GestureDetector(
              onTap: _saveAndClose,
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: pageSlideDuration,
                color: Colors.black.withValues(alpha: isVisible ? 0.4 : 0.0),
              ),
            ),
          ),

          AnimatedPositioned(
            key: const Key('editSheetMotion'),
            duration: _dragHeightDelta == 0 ? pageSlideDuration : Duration.zero,
            curve: Curves.easeOutCubic,
            left: 0, right: 0,
            bottom: isVisible ? 0 : -maxHeight,
            height: targetHeight,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: _handleVerticalDragUpdate,
              onVerticalDragEnd: (details) => _handleVerticalDragEnd(details, minHeight, maxHeight, screenHeight),
              child: Container(
                decoration: AppSurfaces.sheet(theme.brightness),
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Center(
                          child: Container(
                            margin: const EdgeInsets.only(top: 12.0, bottom: 4.0),
                            width: 40, height: 5,
                            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)),
                          ),
                        ),

                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: textInset),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                style: actionStyle,
                                onPressed: _discardAndClose,
                                child: Text('Cancel', style: theme.textTheme.titleMedium?.copyWith(color: _hasModifications ? AppColors.destructiveAction : theme.hintColor)),
                              ),
                              TextButton(
                                style: actionStyle,
                                onPressed: _saveAndClose,
                                child: Text('Done', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.successAction)),
                              ),
                            ],
                          ),
                        ),

                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: chromeInset),
                          child: TextField(
                            controller: _nameController,
                            focusNode: _nameFocus,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _saveAndClose(),
                            minLines: 1, maxLines: 3,
                            style: theme.textTheme.titleMedium,
                            decoration: InputDecoration(
                              hintText: 'Item Name',
                              filled: true,
                              fillColor: theme.cardColor,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.editSheetFieldPadding,
                                vertical: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: fieldRadius,
                                borderSide: BorderSide(color: theme.dividerColor),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: fieldRadius,
                                borderSide: BorderSide(color: theme.dividerColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: fieldRadius,
                                borderSide: const BorderSide(color: AppColors.primaryAction, width: 2),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12.0),

                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom: keyboardHeight > 0
                                  ? keyboardHeight
                                  : safeBottom + AppConstants.editSheetGestureClearance,
                            ),
                            child: NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (notification.metrics.axis == Axis.vertical && _isFullScreen && notification.metrics.pixels <= 0) {
                                if (notification is ScrollUpdateNotification && notification.scrollDelta != null && notification.scrollDelta! < 0) {
                                  setState(() => _dragHeightDelta += notification.scrollDelta!);
                                  return true;
                                }
                                else if (notification is ScrollEndNotification) {
                                  if (_dragHeightDelta < 0) {
                                    _handleVerticalDragEnd(DragEndDetails(primaryVelocity: 0), minHeight, maxHeight, screenHeight);
                                  }
                                }
                              }
                              return false;
                            },
                            child: SingleChildScrollView(
                              physics: _isFullScreen ? const BouncingScrollPhysics() : const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.only(left: chromeInset, right: chromeInset, bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [

                                  Row(
                                    children: [
                                      Expanded(
                                        child: EditFloatingField(
                                          controller: _quantityController,
                                          focusNode: _quantityFocus,
                                          label: 'Quantity',
                                          keyboardType: TextInputType.number,
                                        ),
                                      ),

                                      const SizedBox(width: 12.0),

                                      Expanded(
                                        child: EditFloatingField(
                                          controller: _unitController,
                                          focusNode: _unitFocus,
                                          label: 'Unit',
                                        ),
                                      ),

                                      const SizedBox(width: 12.0),

                                      Container(
                                        decoration: BoxDecoration(
                                          color: theme.cardColor,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: theme.dividerColor),
                                        ),
                                        child: IconButton(
                                            icon: const Icon(Icons.remove_rounded, color: AppColors.destructiveAction),
                                            onPressed: () {
                                              final newQ = ((double.tryParse(_quantityController.text) ?? 0) - 1).clamp(0, 9999).toDouble();
                                              _quantityController.text = formatQuantity(newQ);
                                            }
                                        ),
                                      ),
                                      const SizedBox(width: 6.0),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: theme.cardColor,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: theme.dividerColor),
                                        ),
                                        child: IconButton(
                                            icon: const Icon(Icons.add_rounded, color: AppColors.successAction),
                                            onPressed: () {
                                              final newQ = ((double.tryParse(_quantityController.text) ?? 0) + 1).clamp(0, 9999).toDouble();
                                              _quantityController.text = formatQuantity(newQ);
                                            }
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 24.0),

                                  _sectionTitle(theme, 'Tags'),
                                  const SizedBox(height: 8.0),

                                  GestureDetector(
                                    onTap: () => _tagFocus.requestFocus(),
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(AppConstants.editSheetFieldPadding),
                                      decoration: BoxDecoration(
                                        color: theme.cardColor,
                                        borderRadius: fieldRadius,
                                        border: Border.all(
                                          color: _tagFocus.hasFocus || _editingTag != null
                                              ? AppColors.primaryAction
                                              : theme.dividerColor,
                                          width: _tagFocus.hasFocus || _editingTag != null ? 2 : 1,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6.0, runSpacing: 6.0,
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            children: [
                                              ..._draftItem!.attributeRows.map((tag) => _editingTag == tag
                                                ? _tagEditor(theme)
                                                : Chip(
                                                label: GestureDetector(
                                                  onTap: () => _beginTagEdit(tag),
                                                  child: Text(tag, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primaryAction, fontWeight: FontWeight.w600)),
                                                ),
                                                backgroundColor: AppColors.primaryAction.withValues(alpha: 0.1),
                                                deleteIconColor: AppColors.primaryAction,
                                                deleteIcon: const Icon(Icons.close_rounded, size: 16),
                                                side: BorderSide.none,
                                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                padding: EdgeInsets.zero,
                                                labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                                                onDeleted: () {
                                                  final newTags = List<String>.from(_draftItem!.attributeRows)..remove(tag);
                                                  setState(() => _draftItem = _draftItem!.copyWith(attributeRows: newTags));
                                                },
                                              )),
                                              IntrinsicWidth(
                                                child: TextField(
                                                  controller: _tagInputController,
                                                  focusNode: _tagFocus,
                                                  style: theme.textTheme.titleMedium,
                                                  decoration: InputDecoration(
                                                      hintText: showTagHint ? 'Type a new tag' : '',
                                                      hintStyle: theme.textTheme.titleMedium?.copyWith(
                                                        color: theme.hintColor.withValues(alpha: 0.4),
                                                      ),
                                                      border: InputBorder.none,
                                                      isDense: true,
                                                      contentPadding: const EdgeInsets.symmetric(vertical: 6)
                                                  ),
                                                  onSubmitted: _addTag,
                                                ),
                                              )
                                            ],
                                          ),

                                          if (suggestedTags.isNotEmpty) ...[
                                            const SizedBox(height: 16.0),
                                            SingleChildScrollView(
                                              scrollDirection: Axis.horizontal,
                                              physics: const BouncingScrollPhysics(),
                                              child: Row(
                                                children: suggestedTags.map((tag) => Padding(
                                                  padding: const EdgeInsets.only(right: 6.0),
                                                  child: EditSuggestionChip(
                                                    label: tag,
                                                    onTap: () => _addTag(tag),
                                                  ),
                                                )).toList(),
                                              ),
                                            ),
                                          ]
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 24.0),

                                  _sectionTitle(theme, axis1Label, onTap: () => _openAxisSelector(true, typeId, rawStores)),
                                  const SizedBox(height: 8.0),
                                  _axisPillRow(
                                    rowKey: 'store',
                                    labels: displayStores,
                                    selected: _draftItem!.type,
                                    onSelected: (store) {
                                      setState(() {
                                        final clearing = _draftItem!.type.toLowerCase() == store.toLowerCase();
                                        _draftItem = _draftItem!.copyWith(type: clearing ? 'Any' : store);
                                      });
                                    },
                                    onViewAll: () => _openAxisSelector(true, typeId, rawStores),
                                  ),

                                  const SizedBox(height: 24.0),

                                  _sectionTitle(theme, axis2Label, onTap: () => _openAxisSelector(false, typeId, rawCategories)),
                                  const SizedBox(height: 8.0),
                                  _axisPillRow(
                                    rowKey: 'category',
                                    labels: displayCategories,
                                    selected: _draftItem!.category,
                                    onSelected: (category) {
                                      setState(() {
                                        final clearing = _draftItem!.category.toLowerCase() == category.toLowerCase();
                                        _draftItem = _draftItem!.copyWith(
                                          category: clearing ? 'Everything Else' : category,
                                        );
                                      });
                                    },
                                    onViewAll: () => _openAxisSelector(false, typeId, rawCategories),
                                  ),

                                  const SizedBox(height: 16.0),
                                ],
                              ),
                            ),
                          ),
                          ),
                        ),
                      ],
                    ),

                    if (_unitFocus.hasFocus && allUnits.isNotEmpty)
                      Positioned(
                        left: 0, right: 0,
                        bottom: keyboardHeight,
                        child: Container(
                          height: 70.0,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, -4))],
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding),
                            child: Center(
                              child: Row(
                                children: allUnits.map((u) => Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: EditSuggestionChip(
                                      label: u,
                                      onTap: () {
                                        _unitController.text = u;
                                        setState(() => _draftItem = _draftItem!.copyWith(unit: u));
                                        _unitFocus.unfocus();
                                      },
                                  ),
                                )).toList(),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingEdit {
  final String id;
  final String title;
  final List<String> tags;
  final String type;
  final String category;
  final double quantity;
  final String unit;
  final String? listTypeId;
  final List<String> storeNames;
  final String fallbackAisle;
  final bool categoryManuallyChosen;
  final bool storeManuallyChosen;

  const _PendingEdit({
    required this.id,
    required this.title,
    required this.tags,
    required this.type,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.listTypeId,
    required this.storeNames,
    required this.fallbackAisle,
    required this.categoryManuallyChosen,
    required this.storeManuallyChosen,
  });

  void write(BuildContext context) {
    context.read<ListProvider>().editItem(
          id,
          title,
          tags,
          type,
          category,
          quantity,
          unit,
          listTypeId: listTypeId,
          storeNames: storeNames,
          fallbackAisle: fallbackAisle,
          categoryManuallyChosen: categoryManuallyChosen,
          storeManuallyChosen: storeManuallyChosen,
        );
  }
}