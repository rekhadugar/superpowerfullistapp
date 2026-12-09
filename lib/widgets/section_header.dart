// Location: lib/widgets/section_header.dart

import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

/// Aisle and group heading shared by the open list, completed items, and a shop trip.
class SectionHeader extends StatelessWidget {
  final String title;

  const SectionHeader({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final geometry = FluidGeometry(textScale);

    return Container(
      height: geometry.headerHeight,
      width: double.infinity,
      alignment: Alignment.bottomLeft,
      padding: EdgeInsets.only(
        left: geometry.sectionHeaderHorizontalPadding,
        right: geometry.sectionHeaderHorizontalPadding,
        bottom: AppConstants.headerBottomPadding,
      ),
      color: theme.scaffoldBackgroundColor,
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: AppColors.primaryAction.withValues(alpha: 0.8),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}