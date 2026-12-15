import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

/// One list on the selection page. The name is on the left, the active and
/// total counts are on the right, and the menu holds the list actions.
class ListSelectionCard extends StatelessWidget {
  final String title;
  final String? count;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onMenu;
  final Key? tileKey;

  const ListSelectionCard({
    super.key,
    required this.title,
    this.count,
    this.selected = false,
    this.onTap,
    this.onMenu,
    this.tileKey,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final geometry = FluidGeometry(textScale);
    final radius = BorderRadius.circular(AppConstants.surfaceRadius);
    final edge = selected ? AppColors.primaryAction : Colors.transparent;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        geometry.horizontalPadding,
        0,
        geometry.horizontalPadding,
        AppConstants.listSelectionCardGap,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppSurfaces.card(theme.brightness, selected: selected),
        ),
        child: Material(
          key: tileKey,
          color: theme.cardColor,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: edge, width: selected ? 1.5 : 0),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                geometry.horizontalPadding,
                geometry.nameRowVerticalPadding,
                AppConstants.listSelectionCardGap,
                geometry.nameRowVerticalPadding,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (count != null && count!.isNotEmpty) ...[
                    SizedBox(width: geometry.interElementGap),
                    Text(
                      count!,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                  if (onMenu != null)
                    IconButton(
                      tooltip: 'List options',
                      visualDensity: VisualDensity.compact,
                      onPressed: onMenu,
                      icon: Icon(Icons.more_vert, color: theme.textTheme.titleMedium?.color),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The small circle in front of a list name.
class ListMark extends StatelessWidget {
  final IconData icon;

  const ListMark({super.key, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppConstants.listMarkSize,
      height: AppConstants.listMarkSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryAction.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 18, color: AppColors.primaryAction),
    );
  }
}

/// One of the two actions under the list cards.
class ListSelectionPill extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final Key? buttonKey;

  const ListSelectionPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: AppConstants.listSelectionPillHeight,
      child: FilledButton(
        key: buttonKey,
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryAction,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.listSelectionPillRadius),
          ),
          textStyle: theme.textTheme.titleMedium,
        ),
        child: Text(label),
      ),
    );
  }
}
