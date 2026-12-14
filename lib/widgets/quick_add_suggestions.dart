import 'package:flutter/material.dart';

import '../engine/quick_add_merge.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

class QuickAddSuggestions extends StatelessWidget {
  final String query;
  final List<QuickAddSuggestion> suggestions;
  final FluidGeometry geometry;
  final void Function(QuickAddSuggestion item) onSuggestion;
  final VoidCallback onCreate;

  const QuickAddSuggestions({
    super.key,
    required this.query,
    required this.suggestions,
    required this.geometry,
    required this.onSuggestion,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppConstants.surfaceRadius);

    return DecoratedBox(
      key: const Key('quickAddSuggestionCard'),
      decoration: BoxDecoration(
        color: AppSurfaces.suggestionFill(theme.brightness),
        borderRadius: radius,
        border: Border.all(
          color: theme.dividerColor,
          width: AppConstants.borderWidth,
        ),
        boxShadow: AppSurfaces.card(theme.brightness),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.45,
          ),
          child: ListView(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            children: [
              InkWell(
                onTap: onCreate,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: geometry.horizontalPadding,
                    vertical: geometry.suggestionRowVerticalPadding,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(
                          geometry.suggestionAddIconPadding,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAction.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          color: AppColors.primaryAction,
                          size: geometry.iconSize * 0.9,
                        ),
                      ),
                      SizedBox(width: geometry.checkTitleGap),
                      Expanded(
                        child: Text(
                          'Add "$query"',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.primaryAction,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (suggestions.isNotEmpty)
                Divider(
                  height: 1,
                  color: theme.dividerColor.withValues(alpha: 0.5),
                ),
              ...suggestions.map((item) {
                return InkWell(
                  onTap: () => onSuggestion(item),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: geometry.horizontalPadding,
                      vertical: geometry.suggestionRowVerticalPadding,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          color: theme.textTheme.bodyMedium?.color?.withValues(
                            alpha: 0.5,
                          ),
                          size: geometry.attributeIconSize,
                        ),
                        SizedBox(width: geometry.checkTitleGap),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: theme.textTheme.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: geometry.titleBadgeGap),
                              Row(
                                children: [
                                  Flexible(
                                    child: _MiniBadge(
                                      theme: theme,
                                      text: item.category,
                                      icon: Icons.category_outlined,
                                    ),
                                  ),
                                  SizedBox(width: geometry.checkTitleGap),
                                  Flexible(
                                    child: _MiniBadge(
                                      theme: theme,
                                      text: item.store,
                                      icon: Icons.storefront_outlined,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.north_west_rounded,
                          color: theme.dividerColor,
                          size: geometry.iconSize * 0.7,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final ThemeData theme;
  final String text;
  final IconData icon;

  const _MiniBadge({
    required this.theme,
    required this.text,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: theme.dividerColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: theme.textTheme.bodyMedium?.color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.labelSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
