// Location: lib/widgets/section_header.dart

import 'package:flutter/material.dart';

import '../engine/store_brands.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

/// A settings or form group label. Same blue caption as an aisle heading, without
/// the fixed aisle height.
class PageSectionLabel extends StatelessWidget {
  final String title;

  const PageSectionLabel(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppConstants.headerBottomPadding,
        bottom: AppConstants.headerBottomPadding,
      ),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: AppColors.primaryAction.withValues(alpha: 0.8),
          fontSize: AppConstants.headerFontSize,
        ),
      ),
    );
  }
}

/// Aisle and group heading shared by the open list, recent items, and a shop trip.
/// The compact arrow is only on a category or store header.
class SectionHeader extends StatelessWidget {
  final String title;
  final Color? backgroundColor;
  final bool compact;
  final VoidCallback? onCompactToggle;

  const SectionHeader({
    super.key,
    required this.title,
    this.backgroundColor,
    this.compact = false,
    this.onCompactToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final geometry = FluidGeometry(textScale);
    final brand = StoreBrands.match(title);

    return Container(
      height: geometry.headerHeight,
      width: double.infinity,
      alignment: Alignment.bottomLeft,
      padding: EdgeInsets.only(
        left: geometry.sectionHeaderHorizontalPadding,
        right: geometry.sectionHeaderHorizontalPadding,
        bottom: AppConstants.headerBottomPadding,
      ),
      color: backgroundColor ?? theme.scaffoldBackgroundColor,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: brand?.primary ?? AppColors.primaryAction.withValues(alpha: 0.8),
                fontSize: AppConstants.headerFontSize,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onCompactToggle != null)
            IconButton(
              tooltip: compact ? 'Standard view' : 'Compact view',
              onPressed: onCompactToggle,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              alignment: Alignment.center,
              style: IconButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.square(geometry.iconSize),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              constraints: BoxConstraints.tightFor(
                width: geometry.iconSize,
                height: geometry.iconSize,
              ),
              icon: Icon(
                compact ? Icons.keyboard_arrow_down_rounded : Icons.keyboard_arrow_up_rounded,
                size: geometry.iconSize,
                color: compact ? AppColors.primaryAction : theme.textTheme.titleMedium?.color,
              ),
            ),
        ],
      ),
    );
  }
}