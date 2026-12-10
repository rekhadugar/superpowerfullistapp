import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

/// A tappable choice on a picker page. Same floating card as a list on the
/// Lists page: white surface, soft shadow, name on the left.
class SurfaceChoiceCard extends StatelessWidget {
  final String label;
  final Color? labelColor;
  final bool selected;
  final Widget? trailing;
  final VoidCallback? onTap;

  const SurfaceChoiceCard({
    super.key,
    required this.label,
    this.labelColor,
    this.selected = false,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppConstants.surfaceRadius);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.interElementGap),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppSurfaces.card(theme.brightness, selected: selected),
        ),
        child: Material(
          color: theme.cardColor,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? AppColors.primaryAction : Colors.transparent,
              width: selected ? 1.5 : 0,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.horizontalPadding,
                vertical: AppConstants.nameRowVerticalPadding,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(color: labelColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: AppConstants.interElementGap),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
