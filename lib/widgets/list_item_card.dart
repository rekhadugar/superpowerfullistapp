import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart'; // NEW
import '../providers/macro_list_provider.dart'; // NEW
import '../providers/settings_provider.dart'; // NEW
import '../providers/theme_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../engine/item_layout_engine.dart';
import '../engine/quantity_format.dart';
import '../engine/sort_mode_engine.dart';
import '../engine/store_brands.dart';

class ListItemCard extends StatefulWidget {
  final String title;
  final int nWrap;
  final int nTagRows;
  final List<String> attributeRows;
  final String type;
  final String category;
  /// The list this item belongs to, shown beside the store or category pill.
  final String? sourceListName;
  final SortMode sortMode;
  final double quantity;
  final String unit;
  final bool isHighlighted;
  final int highlightToken;
  final bool isDragging;
  final bool isFeedback;

  final bool isBatchModeActive;
  final bool isBatchSelected;
  final bool isFluidEditing;
  /// 1 while the pills are open, 0 when the row is compact.
  final double pillReveal;
  final bool isCheckingOff;
  final double collapse;

  final VoidCallback onTap;
  final VoidCallback onCheck;
  final VoidCallback onToggleSelection;

  const ListItemCard({
    super.key,
    required this.title,
    this.nWrap = 0,
    this.nTagRows = 0,
    this.attributeRows = const [],
    required this.type,
    required this.category,
    this.sourceListName,
    required this.sortMode,
    required this.quantity,
    required this.unit,
    this.isHighlighted = false,
    this.highlightToken = 0,
    this.isDragging = false,
    this.isFeedback = false,
    this.isBatchModeActive = false,
    this.isBatchSelected = false,
    this.isFluidEditing = false,
    this.pillReveal = 1,
    this.isCheckingOff = false,
    this.collapse = 1,
    required this.onTap,
    required this.onCheck,
    required this.onToggleSelection,
  });

  @override
  State<ListItemCard> createState() => _ListItemCardState();
}

class _ListItemCardState extends State<ListItemCard> with SingleTickerProviderStateMixin {
  late AnimationController _flashController;
  late Animation<Color?> _colorAnimation;

  Offset? _startPosition;
  bool _isGrabbed = false;
  bool _hasMoved = false;
  Timer? _grabTimer;
  bool _wasLongPressed = false;
  DateTime? _touchStartTime;

  @override
  void initState() {
    super.initState();
    _flashController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = Theme.of(context);
    _colorAnimation = ColorTween(begin: theme.cardColor, end: AppColors.primaryAction.withValues(alpha: 0.15))
        .animate(CurvedAnimation(parent: _flashController, curve: Curves.easeInOut));
    if (widget.isHighlighted) _triggerFlash();
  }

  @override
  void didUpdateWidget(ListItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tokenChanged = widget.highlightToken != oldWidget.highlightToken;
    if (widget.isHighlighted && (!oldWidget.isHighlighted || tokenChanged)) _triggerFlash();
  }

  void _triggerFlash() {
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) _flashController.forward().then((_) { if (mounted) _flashController.reverse(); });
    });
  }

  @override
  void dispose() {
    _flashController.dispose();
    _grabTimer?.cancel();
    super.dispose();
  }

  void _handleTap() {
    if (_wasLongPressed) return;

    if (widget.isBatchModeActive) {
      widget.onToggleSelection();
    } else {
      widget.onTap();
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    if (widget.isBatchModeActive) return;

    _startPosition = event.position;
    _hasMoved = false;
    _touchStartTime = DateTime.now();

    _grabTimer = Timer(const Duration(milliseconds: 300), () {
      if (!_hasMoved && mounted) {
        if (context.read<ThemeProvider>().hapticsEnabled) {
          HapticFeedback.selectionClick();
        }
        setState(() => _isGrabbed = true);
      }
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (widget.isBatchModeActive || _startPosition == null) return;

    if ((event.position - _startPosition!).distance > 10.0) {
      _hasMoved = true;
      _grabTimer?.cancel();
      if (_isGrabbed && mounted) setState(() => _isGrabbed = false);
    }
  }

  void _onPointerUp(PointerEvent event) {
    _grabTimer?.cancel();
    if (mounted) setState(() => _isGrabbed = false);

    if (widget.isBatchModeActive || _touchStartTime == null) return;

    final holdMs = DateTime.now().difference(_touchStartTime!).inMilliseconds;
    _startPosition = null;

    if (!_hasMoved && holdMs >= 300) {
      _wasLongPressed = true;
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) _wasLongPressed = false;
      });

      widget.onToggleSelection();
    }
  }

  void _onPointerCancel(PointerEvent event) {
    _grabTimer?.cancel();
    _wasLongPressed = true;
    if (mounted) setState(() => _isGrabbed = false);
    _startPosition = null;

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _wasLongPressed = false;
    });
  }

  // FIXED: Badge generation now consumes the FluidGeometry lens directly
  Widget _buildBadge(ThemeData theme, String text, IconData icon, FluidGeometry geometry, {StoreBrand? brand}) {
    final ink = brand?.primary ?? theme.textTheme.labelSmall?.color;
    return Container(
      height: geometry.badgeHeight,
      padding: EdgeInsets.symmetric(horizontal: geometry.badgeHorizontalPadding),
      decoration: BoxDecoration(
        color: theme.dividerColor.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppConstants.badgeBorderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: geometry.badgeIconSize, color: ink),
          SizedBox(width: geometry.badgeIconGap),
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.labelSmall?.copyWith(color: ink),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    // FIXED: Instantiate the active geometry constraints
    final geometry = FluidGeometry(textScale);

    // --- ALIAS MAPPING ENGINE ---
    final macroProvider = context.watch<MacroListProvider>();
    final settings = context.watch<SettingsProvider>();
    final typeId = macroProvider.activeList?.typeId ?? 'sys_shopping';

    // FIXED: Safely resolve the icon code point without crashing the render tree
    int iconCodePoint = Icons.shopping_bag_outlined.codePoint;
    try {
      final appType = settings.getTypeById(typeId);
      iconCodePoint = appType.iconCodePoint;
    } catch (_) {
      // Silent catch: If the ID isn't in the dictionary, keep the safe fallback icon
    }

    // If sorting by Categories (Axis 2), display the Store (Axis 1) badge for context.
    // A store of Any is omitted, and the scroll cache uses the same rule.
    final bool showAxis1 = widget.sortMode == SortMode.categories;
    final bool showContext = ItemLayoutEngine.showsContextBadge(widget.sortMode, widget.type);
    final bool showTags = ItemLayoutEngine.showsTagRows(widget.attributeRows, widget.nTagRows);
    final sourceList = widget.sourceListName?.trim() ?? '';
    final bool showSourceList = sourceList.isNotEmpty;
    final bool pillsPossible = showContext || showTags || showSourceList;
    final double reveal = pillsPossible ? widget.pillReveal.clamp(0.0, 1.0) : 0.0;
    final String contextBadgeText = showAxis1 ? widget.type : widget.category;

    // Dynamically assign the list's main icon to Axis 1, and a generic folder to Axis 2
    final IconData contextIcon = showAxis1
        ? IconData(iconCodePoint, fontFamily: 'MaterialIcons')
        : Icons.folder_outlined;

    final rowHeight = geometry.titleRowHeight(widget.nWrap);
    final nameTop = pillsPossible ? geometry.revealedNameTop(reveal) : geometry.nameRowVerticalPadding;
    final nameBottom = pillsPossible ? geometry.revealedNameBottom(reveal) : geometry.nameRowVerticalPadding;
    final hitWidth = geometry.checkHitTargetWidth;
    final hitHeight = geometry.checkHitTargetHeight(widget.nWrap);
    final hitLeft = geometry.horizontalPadding + (geometry.checkSlotWidth - hitWidth) / 2;
    final hitTop = nameTop + (rowHeight - hitHeight) / 2;

    final card = AnimatedScale(
      scale: _isGrabbed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        onTap: _handleTap,
        behavior: HitTestBehavior.opaque,
        child: Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: _onPointerCancel,
          child: AnimatedBuilder(
            animation: _colorAnimation,
            builder: (context, child) {
              Color? backgroundColor = (widget.isBatchSelected || widget.isFluidEditing)
                  ? AppColors.primaryAction.withValues(alpha: 0.08)
                  : theme.cardColor;

              if (_flashController.isAnimating) backgroundColor = _colorAnimation.value;

              if (widget.isCheckingOff) {
                backgroundColor = Color.alphaBlend(
                  AppColors.successAction.withValues(alpha: 0.18),
                  backgroundColor ?? theme.cardColor,
                );
              }

              return Container(
                margin: widget.isFeedback ? EdgeInsets.zero : const EdgeInsets.only(bottom: AppConstants.cardMargin),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: widget.isFeedback ? BorderRadius.circular(12.0) : null,
                  border: widget.isFeedback ? Border.all(color: AppColors.primaryAction.withValues(alpha: 0.3), width: 1.5) : Border(bottom: BorderSide(color: theme.dividerColor, width: AppConstants.borderWidth)),
                ),
                child: Opacity(
                  opacity: widget.isDragging ? 0.0 : 1.0,
                  child: Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding),
                        child: child,
                      ),
                      Positioned(
                        left: hitLeft,
                        top: hitTop,
                        width: hitWidth,
                        height: hitHeight,
                        child: GestureDetector(
                          onTap: () => widget.isBatchModeActive ? widget.onToggleSelection() : widget.onCheck(),
                          behavior: HitTestBehavior.opaque,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: widget.isFeedback ? MainAxisSize.min : MainAxisSize.max,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: nameTop),
                  child: SizedBox(
                    height: geometry.titleRowHeight(widget.nWrap),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: geometry.checkSlotWidth,
                          height: rowHeight,
                          child: Icon(
                            widget.isCheckingOff || (widget.isBatchModeActive && widget.isBatchSelected) ? Icons.check_circle : Icons.circle_outlined,
                            size: geometry.iconSize,
                            color: widget.isCheckingOff
                                ? AppColors.successAction
                                : widget.isBatchModeActive && widget.isBatchSelected
                                    ? AppColors.primaryAction
                                    : theme.dividerColor,
                          ),
                        ),
                        SizedBox(width: geometry.checkTitleGap),
                        Expanded(
                          child: Text(
                            widget.quantity > 0 ? _titleWithQuantity(widget.title, widget.quantity, widget.unit) : widget.title,
                            maxLines: AppConstants.maxTitleLines, overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (reveal > 0) ...[
                  SizedBox(height: geometry.titleBadgeGap * reveal),
                  ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: reveal,
                      child: Opacity(
                        opacity: reveal,
                        child: Padding(
                          padding: EdgeInsets.only(left: geometry.pillIconNameOffset),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (showContext || showSourceList)
                                SizedBox(
                                  height: geometry.attributeRowHeight,
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (showContext)
                                        _buildBadge(
                                          theme,
                                          contextBadgeText,
                                          contextIcon,
                                          geometry,
                                          brand: StoreBrands.match(contextBadgeText),
                                        ),
                                      if (showContext && showSourceList) const SizedBox(width: 8),
                                      if (showSourceList)
                                        _buildBadge(
                                          theme,
                                          sourceList,
                                          Icons.format_list_bulleted_rounded,
                                          geometry,
                                        ),
                                    ],
                                  ),
                                ),
                              if (showTags)
                                SizedBox(
                                  width: double.infinity,
                                  height: widget.nTagRows * geometry.attributeRowHeight,
                                  child: Wrap(spacing: 8.0, runSpacing: 6.0, children: widget.attributeRows.map((attr) => _buildBadge(theme, attr, Icons.sell_outlined, geometry)).toList()),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                SizedBox(height: nameBottom),
              ],
            ),
          ),
        ),
      ),
    );

    final factor = widget.collapse.clamp(0.0, 1.0);
    if (factor >= 1) return card;
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: factor,
        child: card,
      ),
    );
  }
}

String _titleWithQuantity(String title, double quantity, String unit) {
  final count = formatQuantity(quantity);
  final trimmed = unit.trim();
  if (trimmed.isEmpty) return '$title - $count';
  return '$title - $count $trimmed';
}