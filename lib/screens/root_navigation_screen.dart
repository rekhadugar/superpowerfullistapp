// Location: lib/screens/root_navigation_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../engine/lists_tab_destination.dart';
import '../providers/list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/shopping_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import 'list_selection_screen.dart';
import 'main_screen.dart';
import 'shopping_mode_screen.dart';
import 'profile_screen.dart'; // FIXED: Added new import

class RootNavigationScreen extends StatefulWidget {
  const RootNavigationScreen({super.key});

  @override
  State<RootNavigationScreen> createState() => _RootNavigationScreenState();
}

class _RootNavigationScreenState extends State<RootNavigationScreen> {
  int _currentIndex = 0;
  bool _pickerOpen = false;
  bool _isScrollVisible = true;

  final List<Widget> _screens = [
    const MainScreen(),
    const ShoppingModeScreen(),
    const ProfileScreen(), // FIXED: Replaced GlobalSettingsScreen
  ];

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
            final next = ListsTabDestination.afterListsTap(
              onListsTab: _currentIndex == 0,
              pickerOpen: _pickerOpen,
            );
            setState(() {
              _currentIndex = 0;
              _pickerOpen = next.pickerOpen;
            });
            return;
          }

          setState(() {
            _currentIndex = index;
            _pickerOpen = false;
          });

          if (index == 1) {
            final macroLists = context.read<MacroListProvider>().lists;
            context.read<ShoppingProvider>().initializeShoppingMode(macroLists);
          }
        },
        behavior: HitTestBehavior.opaque,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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

    // FIXED: Bottom bar now collapses seamlessly when selection mode is active
    final bool showBottomNav = _isScrollVisible && !isEditing && !isBatchMode;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _handleScroll,
            child: IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),
          ),
          if (_currentIndex == 0 && _pickerOpen)
            Positioned.fill(
              child: ListSelectionScreen(
                onOpenList: (id) {
                  context.read<MacroListProvider>().setActiveList(id);
                  setState(() => _pickerOpen = false);
                },
              ),
            ),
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
                    _buildNavItem(Icons.storefront_rounded, 'Shop Mode', 1, theme),
                    _buildNavItem(Icons.person_outline_rounded, 'Profile', 2, theme),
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