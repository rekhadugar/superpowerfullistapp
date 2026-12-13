import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

/// One list on the selection page. A colored mark sits at the left, the way
/// Reminders and Things mark a list, and the card itself floats.
class ListSelectionCard extends StatelessWidget {
  final String title;
  final String? detail;
  final String? caption;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;
  final Key? tileKey;

  const ListSelectionCard({
    super.key,
    required this.title,
    this.detail,
    this.caption,
    this.selected = false,
    this.onTap,
    this.leading,
    this.trailing,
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
        geometry.interElementGap,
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
              padding: EdgeInsets.all(geometry.horizontalPadding),
              child: Row(
                children: [
                  if (leading != null) ...[
                    leading!,
                    SizedBox(width: geometry.interElementGap),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (detail != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            detail!,
                            style: theme.textTheme.bodyMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (caption != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            caption!,
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    SizedBox(width: geometry.interElementGap),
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
