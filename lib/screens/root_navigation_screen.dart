// Location: lib/screens/root_navigation_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../engine/list_picker_transition.dart';
import '../engine/list_selection.dart';
import '../engine/lists_tab_destination.dart';
import '../engine/page_slide.dart';
import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/theme_provider.dart';
import '../services/auth_service.dart';
import '../services/push_alert_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/list_picker_flight.dart';
import '../widgets/list_picker_motion.dart';
import 'coming_soon_screen.dart';
import 'list_selection_screen.dart';
import 'main_screen.dart';
import 'profile_screen.dart'; // FIXED: Added new import

class RootNavigationScreen extends StatefulWidget {
  const RootNavigationScreen({super.key});

  @override
  State<RootNavigationScreen> createState() => _RootNavigationScreenState();
}

class _RootNavigationScreenState extends State<RootNavigationScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  int _tabFrom = 0;
  int _tabTo = 0;
  bool _pickerOpen = false;
  bool _isScrollVisible = true;
  late final AnimationController _pickerMotion;
  late final CurvedAnimation _pickerCurve;
  late final AnimationController _tabMotion;
  late final CurvedAnimation _tabCurve;
  late final List<Widget> _screens;
  final GlobalKey _stackKey = GlobalKey();
  final ListPickerFlight _flight = ListPickerFlight();
  bool _cardZoomFallback = false;
  MacroListProvider? _macros;
  SettingsProvider? _settings;

  @override
  void initState() {
    super.initState();
    _pickerMotion = AnimationController(vsync: this, duration: pageSlideDuration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && _pickerOpen && mounted) {
          setState(() => _pickerOpen = false);
        }
        _flight.touch();
      })
      ..addListener(_flight.touch);
    _pickerCurve = CurvedAnimation(
      parent: _pickerMotion,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _flight.motion = _pickerCurve;
    _tabMotion = AnimationController(vsync: this, duration: pageSlideDuration);
    _tabCurve = CurvedAnimation(
      parent: _tabMotion,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _screens = [
      MainScreen(onBackToSelection: _showSelection),
      const ComingSoonScreen(
        title: 'Recipes',
        message: 'Recipes are coming soon.',
      ),
      const ComingSoonScreen(
        title: 'Meal Planner',
        message: 'Meal Planner is coming soon.',
      ),
      const ProfileScreen(),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final macros = context.read<MacroListProvider>();
    final settings = context.read<SettingsProvider>();
    if (!identical(_macros, macros)) {
      _macros?.removeListener(_dropRetiredSettingsWhenOwnedListsAreGone);
      _macros?.removeListener(_openPendingAlert);
      _macros = macros;
      _macros!.addListener(_dropRetiredSettingsWhenOwnedListsAreGone);
      _macros!.addListener(_openPendingAlert);
      PushAlertService.instance.removeListener(_openPendingAlert);
      PushAlertService.instance.addListener(_openPendingAlert);
    }
    if (!identical(_settings, settings)) {
      _settings?.removeListener(_dropRetiredSettingsWhenOwnedListsAreGone);
      _settings = settings;
      _settings!.addListener(_dropRetiredSettingsWhenOwnedListsAreGone);
    }
    _dropRetiredSettingsWhenOwnedListsAreGone();
    _openPendingAlert();
  }

  void _openPendingAlert() {
    if (PushAlertService.instance.pendingListId == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPendingAlert());
  }

  void _showPendingAlert() {
    final listId = PushAlertService.instance.pendingListId;
    if (listId == null || !mounted) return;
    final macros = context.read<MacroListProvider>();
    if (!macros.isInitialized) return;
    PushAlertService.instance.takePendingListId();
    if (!macros.lists.any((list) => list.id == listId)) {
      if (_currentIndex != 3) {
        setState(() {
          _beginTabSlide(3);
          _snapToList();
        });
      } else if (_pickerOpen) {
        _hideSelection();
      }
      return;
    }
    macros.setActiveList(listId);
    if (_currentIndex != 0) {
      setState(() => _beginTabSlide(0));
    }
    if (_pickerOpen) _hideSelection(sourceId: listId);
  }

  void _dropRetiredSettingsWhenOwnedListsAreGone() {
    final uid = AuthService.currentUserId;
    final macros = _macros;
    final settings = _settings;
    if (uid == null || macros == null || settings == null) return;
    if (!macros.isInitialized || !settings.isInitialized) return;
    if (ownedNonShoppingLists(macros.lists, uid).isNotEmpty) return;
    settings.dropRetiredTypeSettings();
  }

  @override
  void dispose() {
    PushAlertService.instance.removeListener(_openPendingAlert);
    _macros?.removeListener(_openPendingAlert);
    _macros?.removeListener(_dropRetiredSettingsWhenOwnedListsAreGone);
    _settings?.removeListener(_dropRetiredSettingsWhenOwnedListsAreGone);
    _flight.dispose();
    _pickerCurve.dispose();
    _pickerMotion.dispose();
    _tabCurve.dispose();
    _tabMotion.dispose();
    super.dispose();
  }

  void _showSelection() {
    _beginCardFlight();
    setState(() => _pickerOpen = true);
    _pickerMotion.forward();
    _captureFlightAfterFrame();
  }

  void _hideSelection({String? sourceId}) {
    if (sourceId != null) _flight.sourceId = sourceId;
    _beginCardFlight();
    _pickerMotion.reverse();
    _captureFlightAfterFrame();
  }

  String _openCardId() {
    final macros = context.read<MacroListProvider>();
    return listPickerCardId(combinedTypeId: macros.combinedTypeId, listId: macros.activeListId);
  }

  void _beginCardFlight() {
    final cardZoom = context.read<ThemeProvider>().listPickerTransition == ListPickerTransition.cardZoom;
    _cardZoomFallback = false;
    _flight.cardZoom = cardZoom;
    _flight.cardBox = null;
    _flight.headerBox = null;
    if (!cardZoom) return;
    if (_flight.sourceId.isEmpty) _flight.sourceId = _openCardId();
    _measureFlight();
  }

  void _captureFlightAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_flight.cardZoom) return;
      _measureFlight();
      if (_flight.cardBox == null) {
        _flight.cardZoom = false;
        _cardZoomFallback = true;
        setState(() {});
      }
      _flight.touch();
    });
  }

  void _measureFlight() {
    final ancestor = _stackKey.currentContext?.findRenderObject();
    if (ancestor is! RenderBox) return;
    _flight.cardBox = _boxOf(_flight.cardKey(_flight.sourceId), ancestor, AppConstants.surfaceRadius) ?? _flight.cardBox;
  }

  ListPickerBox? _boxOf(GlobalKey key, RenderBox ancestor, double radius) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final origin = box.localToGlobal(Offset.zero, ancestor: ancestor);
    return ListPickerBox(
      left: origin.dx,
      top: origin.dy,
      width: box.size.width,
      height: box.size.height,
      radius: radius,
    );
  }

  Widget _selectionLayer(ListPickerTransition pickerTransition) {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _pickerCurve,
        builder: (context, child) {
          return IgnorePointer(
            ignoring: pickerTransition == ListPickerTransition.cardZoom && _pickerCurve.value < 1,
            child: ListPickerMotion(
              pose: listPickerSelectionPose(pickerTransition, _pickerCurve.value),
              child: child!,
            ),
          );
        },
        child: ListSelectionScreen(
          currentUserId: AuthService.currentUserId ?? '',
          onOpenList: (id) {
            context.read<MacroListProvider>().setActiveList(id);
            _hideSelection(sourceId: id);
          },
          onOpenCombined: (typeId) {
            context.read<MacroListProvider>().openCombined(typeId);
            _hideSelection(sourceId: listPickerCardId(combinedTypeId: typeId));
          },
        ),
      ),
    );
  }

  ListPickerTransition _pageTransition(ListPickerTransition chosen) {
    if (chosen == ListPickerTransition.cardZoom && _cardZoomFallback) {
      return ListPickerTransition.zoomOut;
    }
    return chosen;
  }

  void _snapToList() {
    _pickerOpen = false;
    _pickerMotion.value = 0;
  }

  void _beginTabSlide(int index) {
    if (index == _currentIndex) return;
    _tabFrom = _currentIndex;
    _tabTo = index;
    _currentIndex = index;
    _tabMotion.forward(from: 0);
  }

  Offset _tabOffset(int index) {
    if (_tabFrom == _tabTo || (index != _tabFrom && index != _tabTo)) {
      return index == _currentIndex ? Offset.zero : const Offset(3, 0);
    }
    return tabSlideOffset(index: index, from: _tabFrom, to: _tabTo, t: _tabCurve.value);
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification is UserScrollNotification) {
      if (notification.direction == ScrollDirection.forward) {
        if (!_isScrollVisible) setState(() => _isScrollVisible = true);
      } else if (notification.direction == ScrollDirection.reverse) {
        if (_isScrollVisible) setState(() => _isScrollVisible = false);
      }
    }
    return false;
  }

  Widget _buildNavItem(IconData icon, String label, int index, ThemeData theme) {
    final isSelected = _currentIndex == index;
    final unselectedColor = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.5) ?? Colors.grey;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (index == 0) {
            final onListsTab = _currentIndex == 0;
            final next = ListsTabDestination.afterListsTap(
              onListsTab: onListsTab,
              pickerOpen: _pickerOpen,
            );
            if (!onListsTab) {
              setState(() {
                _beginTabSlide(0);
                _snapToList();
              });
              return;
            }
            setState(() => _currentIndex = 0);
            if (next.pickerOpen) {
              _flight.sourceId = _openCardId();
              _showSelection();
            } else {
              _hideSelection(sourceId: _openCardId());
            }
            return;
          }

          setState(() {
            _beginTabSlide(index);
            _snapToList();
          });
        },
        behavior: HitTestBehavior.opaque,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.navBarItemHorizontalPadding,
              vertical: AppConstants.navBarItemVerticalPadding,
            ),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primaryAction.withValues(alpha: 0.10) : Colors.transparent,
              borderRadius: BorderRadius.circular(AppConstants.navBarRadius),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: isSelected ? AppColors.primaryAction : unselectedColor, size: 26),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isSelected ? AppColors.primaryAction : unselectedColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final theme = Theme.of(context);
    const barHeight = AppConstants.navBarHeight;

    final isEditing = context.watch<ListProvider>().editItemId != null;
    final isBatchMode = context.watch<ListProvider>().isBatchModeActive; // NEW: Track selection state
    final pickerTransition = _pageTransition(context.watch<ThemeProvider>().listPickerTransition);

    // FIXED: Bottom bar now collapses seamlessly when selection mode is active
    final bool showBottomNav = _isScrollVisible && !isEditing && !isBatchMode;

    return ListPickerFlightScope(
      flight: _flight,
      child: Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        key: _stackKey,
        children: [
          if (pickerTransition == ListPickerTransition.cardZoom && _currentIndex == 0 && _pickerOpen)
            _selectionLayer(pickerTransition),
          NotificationListener<ScrollNotification>(
            onNotification: _handleScroll,
            child: AnimatedBuilder(
              animation: Listenable.merge([_pickerCurve, _tabCurve]),
              builder: (context, _) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    for (var index = 0; index < _screens.length; index++)
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: index != _currentIndex || (index == 0 && _pickerCurve.value > 0),
                          child: FractionalTranslation(
                            translation: _tabOffset(index),
                            child: index == 0
                                ? (pickerTransition == ListPickerTransition.cardZoom && _pickerOpen
                                    ? ListPickerCardExpand(
                                        flight: _flight,
                                        child: _screens[0],
                                      )
                                    : ListPickerMotion(
                                        pose: listPickerListPose(pickerTransition, _pickerCurve.value),
                                        child: _screens[0],
                                      ))
                                : _screens[index],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (pickerTransition != ListPickerTransition.cardZoom && _currentIndex == 0 && _pickerOpen)
            _selectionLayer(pickerTransition),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            left: AppConstants.horizontalPadding,
            right: AppConstants.horizontalPadding,
            bottom: showBottomNav
                ? safeBottom + AppConstants.navBarFloatGap
                : -(barHeight + safeBottom + AppConstants.navBarFloatGap + 20),
            height: barHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(AppConstants.navBarRadius),
                boxShadow: AppSurfaces.bar(theme.brightness),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppConstants.navBarRadius),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  children: [
                    _buildNavItem(Icons.format_list_bulleted_rounded, 'Lists', 0, theme),
                    _buildNavItem(Icons.menu_book_outlined, 'Recipes', 1, theme),
                    _buildNavItem(Icons.calendar_month_outlined, 'Meal Planner', 2, theme),
                    _buildNavItem(Icons.person_outline_rounded, 'Profile', 3, theme),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}