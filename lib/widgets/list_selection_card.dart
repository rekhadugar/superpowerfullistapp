import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

/// One rectangular list on the selection page.
class ListSelectionCard extends StatelessWidget {
  final String title;
  final String? detail;
  final String? caption;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? trailing;

  const ListSelectionCard({
    super.key,
    required this.title,
    this.detail,
    this.caption,
    this.selected = false,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final geometry = FluidGeometry(textScale);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        geometry.horizontalPadding,
        0,
        geometry.horizontalPadding,
        geometry.interElementGap,
      ),
      child: Material(
        color: theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.editFieldRadius),
          side: BorderSide(
            color: selected ? AppColors.primaryAction : theme.dividerColor,
            width: selected ? 1.5 : AppConstants.borderWidth,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppConstants.editFieldRadius),
          child: Padding(
            padding: EdgeInsets.all(geometry.horizontalPadding),
            child: Row(
              children: [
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
    );
  }
}
