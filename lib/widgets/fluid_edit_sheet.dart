// Location: lib/widgets/fluid_edit_sheet.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/shopping_provider.dart';
import '../engine/edit_choice_engine.dart';
import '../models/list_item.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../screens/axis_selector_screen.dart';
import 'edit_sheet_controls.dart';

class FluidEditSheet extends StatefulWidget {
  const FluidEditSheet({super.key});

  @override
  State<FluidEditSheet> createState() => _FluidEditSheetState();
}

class _FluidEditSheetState extends State<FluidEditSheet> {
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

  bool _isFullScreen = false;
  double _dragHeightDelta = 0.0;
  String? _flashingChipLabel;

  @override
  void initState() {
    super.initState();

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
      final val = int.tryParse(_quantityController.text) ?? 0;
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

          _quantityController.text = item.quantity > 0 ? item.quantity.toString() : '';
          _unitController.text = item.unit;

          _isFullScreen = provider.isFullEditRequested;
          _dragHeightDelta = 0.0;
        }
      } else if (provider.isFullEditRequested && !_isFullScreen) {
        _isFullScreen = true;
      }
    } else if (_originalItem != null) {
      _isFullScreen = false;
      _dragHeightDelta = 0.0;

      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && provider.editItemId == null) {
          setState(() {
            _originalItem = null;
            _draftItem = null;
            _nameController.clear();
            _quantityController.clear();
            _unitController.clear();
            _tagInputController.clear();
          });
        }
      });
    }
  }

  ListItem? _findItem(ListProvider provider, List<ListItem> shoppingItems, String id) {
    int index = provider.displayList.indexWhere((i) => i is ListItem && i.id == id);
    if (index != -1) return provider.displayList[index] as ListItem;

    index = provider.checkedDisplayList.indexWhere((i) => i is ListItem && i.id == id);
    if (index != -1) return provider.checkedDisplayList[index] as ListItem;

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
      if (_draftItem == null || _originalItem == null) return;

      if (_tagInputController.text.trim().isNotEmpty) {
        _addTag(_tagInputController.text);
      }

      final provider = context.read<ListProvider>();
      FocusManager.instance.primaryFocus?.unfocus();

      if (_hasModifications) {
        provider.editItem(
          _originalItem!.id,
          _draftItem!.title.trim().isEmpty ? _originalItem!.title : _draftItem!.title.trim(),
          _draftItem!.attributeRows,
          _draftItem!.type,
          _draftItem!.category,
          _draftItem!.quantity,
          _draftItem!.unit,
        );
      }
    } finally {
      // Guaranteed execution prevents the sheet from getting stuck
      context.read<ListProvider>().setFullEditRequest(false);
      context.read<ListProvider>().setEditItem(null);
    }
  }

  void _discardAndClose() {
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<ListProvider>().setFullEditRequest(false);
    context.read<ListProvider>().setEditItem(null);
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragHeightDelta -= details.delta.dy;
    });
  }

  void _handleVerticalDragEnd(DragEndDetails details, double minHeight, double maxHeight, double screenHeight) {
    final velocity = details.primaryVelocity ?? 0.0;
    final currentHeight = (_isFullScreen ? maxHeight : minHeight) + _dragHeightDelta;
    final bool startedFullScreen = _isFullScreen;

    setState(() {
      _dragHeightDelta = 0.0;

      if (velocity < -500) {
        _isFullScreen = true;
      } else if (velocity > 500) {
        _saveAndClose();
      } else {
        if (startedFullScreen) {
          if (currentHeight < maxHeight - 50.0) {
            _saveAndClose();
          } else {
            _isFullScreen = true;
          }
        } else {
          if (currentHeight > screenHeight * 0.70) {
            _isFullScreen = true;
          } else if (currentHeight < minHeight - 50) {
            _saveAndClose();
          } else {
            _isFullScreen = false;
          }
        }
      }
    });
  }

  void _openAxisSelector(bool isAxis1, String typeId) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AxisSelectorScreen(isAxis1: isAxis1, typeId: typeId)),
    );

    if (result != null && mounted) {
      setState(() {
        if (isAxis1) {
          _draftItem = _draftItem!.copyWith(type: result);
        } else {
          _draftItem = _draftItem!.copyWith(category: result);
        }
        _flashingChipLabel = result;
      });

      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _flashingChipLabel = null);
      });
    }
  }

  List<String> _getPopularList(ListProvider provider, List<ListItem> shoppingItems, String propertyType, List<String> baseSettings) {
    final dict = provider.searchSmartDictionary('');
    final dictValues = dict.map((item) => propertyType == 'store' ? item.store : item.category);
    final activeItems = [...provider.displayList, ...provider.checkedDisplayList, ...shoppingItems];
    final itemValues = activeItems.whereType<ListItem>().map((item) => propertyType == 'store' ? item.type : item.category);
    return EditChoiceEngine.appendUnique(
      EditChoiceEngine.appendUnique(baseSettings, dictValues, excluded: EditChoiceEngine.placeholders),
      itemValues,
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

  List<String> _getFittingItems(List<String> items, double maxWidth, ThemeData theme) {
    final style = theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold) ??
        const TextStyle(fontSize: 14, fontWeight: FontWeight.bold);
    return EditChoiceEngine.chipsThatFit(labels: items, maxWidth: maxWidth, style: style);
  }

  List<String> _getPopularUnits(ListProvider provider) {
    final dict = provider.searchSmartDictionary('');
    return EditChoiceEngine.units(dict.map((item) => item.unit));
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ListProvider>();
    if (_draftItem == null) return const SizedBox.shrink();
    final shoppingItems = context.watch<ShoppingProvider>().shoppingModeItems;

    final isVisible = provider.editItemId != null;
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

    final macroProvider = context.watch<MacroListProvider>();
    final settings = context.watch<SettingsProvider>();
    final typeId = macroProvider.activeList?.typeId ?? 'sys_shopping';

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

    final double maxWrapWidth = MediaQuery.of(context).size.width - (geometry.horizontalPadding * 2);

    List<String> rawCategories = _getPopularList(provider, shoppingItems, 'category', axis2Base);
    if (_draftItem!.category.isNotEmpty && _draftItem!.category != 'Everything Else' && !rawCategories.contains(_draftItem!.category)) {
      rawCategories.insert(0, _draftItem!.category);
    }
    if (_draftItem!.category != 'Everything Else' && rawCategories.contains(_draftItem!.category)) {
      rawCategories.remove(_draftItem!.category);
      rawCategories.insert(0, _draftItem!.category);
    }
    final displayCategories = _getFittingItems(rawCategories, maxWrapWidth, theme);

    List<String> rawStores = _getPopularList(provider, shoppingItems, 'store', axis1Base);
    if (_draftItem!.type.isNotEmpty && _draftItem!.type != 'Any' && !rawStores.contains(_draftItem!.type)) {
      rawStores.insert(0, _draftItem!.type);
    }
    if (_draftItem!.type != 'Any' && rawStores.contains(_draftItem!.type)) {
      rawStores.remove(_draftItem!.type);
      rawStores.insert(0, _draftItem!.type);
    }
    final displayStores = _getFittingItems(rawStores, maxWrapWidth, theme);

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
                duration: const Duration(milliseconds: 300),
                color: Colors.black.withValues(alpha: isVisible ? 0.4 : 0.0),
              ),
            ),
          ),

          AnimatedPositioned(
            duration: _dragHeightDelta == 0 ? const Duration(milliseconds: 300) : Duration.zero,
            curve: Curves.easeOutCubic,
            left: 0, right: 0,
            bottom: isVisible ? 0 : -maxHeight,
            height: targetHeight,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: _handleVerticalDragUpdate,
              onVerticalDragEnd: (details) => _handleVerticalDragEnd(details, minHeight, maxHeight, screenHeight),
              child: Container(
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(AppConstants.editSheetTopRadius)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, -5))],
                ),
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
                          padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding, vertical: 0.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                onPressed: _discardAndClose,
                                child: Text('Cancel', style: TextStyle(color: _hasModifications ? AppColors.destructiveAction : theme.hintColor, fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                              TextButton(
                                onPressed: _saveAndClose,
                                child: const Text('Done', style: TextStyle(color: AppColors.successAction, fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),

                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding),
                          child: TextField(
                            controller: _nameController,
                            focusNode: _nameFocus,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _saveAndClose(),
                            minLines: 1, maxLines: 3,
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                            decoration: InputDecoration(
                              hintText: 'Item Name',
                              filled: true, fillColor: theme.cardColor,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16.0), borderSide: BorderSide.none),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16.0), borderSide: const BorderSide(color: AppColors.primaryAction, width: 2.0)),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12.0),

                        Expanded(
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
                              padding: EdgeInsets.only(left: geometry.horizontalPadding, right: geometry.horizontalPadding, bottom: keyboardHeight + safeBottom + 20.0),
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
                                        decoration: BoxDecoration(color: theme.cardColor, shape: BoxShape.circle),
                                        child: IconButton(
                                            icon: const Icon(Icons.remove_rounded, color: AppColors.destructiveAction),
                                            onPressed: () {
                                              final newQ = ((int.tryParse(_quantityController.text) ?? 0) - 1).clamp(0, 9999);
                                              _quantityController.text = newQ.toString();
                                            }
                                        ),
                                      ),
                                      const SizedBox(width: 6.0),
                                      Container(
                                        decoration: BoxDecoration(color: theme.cardColor, shape: BoxShape.circle),
                                        child: IconButton(
                                            icon: const Icon(Icons.add_rounded, color: AppColors.successAction),
                                            onPressed: () {
                                              final newQ = ((int.tryParse(_quantityController.text) ?? 0) + 1).clamp(0, 9999);
                                              _quantityController.text = newQ.toString();
                                            }
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 24.0),

                                  Text('Tags', style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.hintColor)),
                                  const SizedBox(height: 8.0),

                                  GestureDetector(
                                    onTap: () => _tagFocus.requestFocus(),
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      constraints: const BoxConstraints(minHeight: 120.0),
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12.0),
                                      decoration: BoxDecoration(
                                        color: theme.cardColor,
                                        borderRadius: BorderRadius.circular(16.0),
                                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6.0, runSpacing: 6.0,
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            children: [
                                              ..._draftItem!.attributeRows.map((tag) => Chip(
                                                label: Text(tag, style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.bold, fontSize: 12)),
                                                backgroundColor: AppColors.primaryAction.withValues(alpha: 0.1),
                                                deleteIconColor: AppColors.primaryAction,
                                                deleteIcon: const Icon(Icons.close_rounded, size: 14),
                                                side: BorderSide.none,
                                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                padding: EdgeInsets.zero,
                                                labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: -2),
                                                onDeleted: () {
                                                  final newTags = List<String>.from(_draftItem!.attributeRows)..remove(tag);
                                                  setState(() => _draftItem = _draftItem!.copyWith(attributeRows: newTags));
                                                },
                                              )),
                                              IntrinsicWidth(
                                                child: TextField(
                                                  controller: _tagInputController,
                                                  focusNode: _tagFocus,
                                                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 14),
                                                  decoration: InputDecoration(
                                                      hintText: showTagHint ? 'Type a new tag' : '',
                                                      hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                                        color: theme.hintColor.withValues(alpha: 0.4),
                                                        fontWeight: FontWeight.normal,
                                                        fontSize: 14,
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

                                  Text(axis1Label, style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.hintColor)),
                                  const SizedBox(height: 8.0),
                                  Wrap(
                                    spacing: AppConstants.editChipSpacing, runSpacing: AppConstants.editChipSpacing,
                                    children: [
                                      ...displayStores.map((store) => EditChoiceChip(
                                        label: store,
                                        isSelected: _draftItem!.type == store,
                                        isFlashing: _flashingChipLabel == store,
                                        onTap: () {
                                          if (_draftItem!.type == store) {
                                            setState(() => _draftItem = _draftItem!.copyWith(type: 'Any'));
                                          } else {
                                            setState(() => _draftItem = _draftItem!.copyWith(type: store));
                                          }
                                        },
                                      )),
                                      EditChoiceChip(
                                        label: EditChoiceEngine.addChipLabel,
                                        isSelected: false,
                                        isAction: true,
                                        isFlashing: _flashingChipLabel == EditChoiceEngine.addChipLabel,
                                        onTap: () => _openAxisSelector(true, typeId),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 24.0),

                                  Text(axis2Label, style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.hintColor)),
                                  const SizedBox(height: 8.0),
                                  Wrap(
                                    spacing: AppConstants.editChipSpacing, runSpacing: AppConstants.editChipSpacing,
                                    children: [
                                      ...displayCategories.map((cat) => EditChoiceChip(
                                        label: cat,
                                        isSelected: _draftItem!.category == cat,
                                        isFlashing: _flashingChipLabel == cat,
                                        onTap: () {
                                          if (_draftItem!.category == cat) {
                                            setState(() => _draftItem = _draftItem!.copyWith(category: 'Everything Else'));
                                          } else {
                                            setState(() => _draftItem = _draftItem!.copyWith(category: cat));
                                          }
                                        },
                                      )),
                                      EditChoiceChip(
                                        label: EditChoiceEngine.addChipLabel,
                                        isSelected: false,
                                        isAction: true,
                                        isFlashing: _flashingChipLabel == EditChoiceEngine.addChipLabel,
                                        onTap: () => _openAxisSelector(false, typeId),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 48.0),
                                ],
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