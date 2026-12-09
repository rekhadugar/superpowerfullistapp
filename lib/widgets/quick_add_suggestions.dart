import 'package:flutter/material.dart';

import '../data/mock_global_dictionary.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

class QuickAddSuggestions extends StatelessWidget {
  final String query;
  final List<SmartItem> suggestions;
  final FluidGeometry geometry;
  final void Function(SmartItem item) onSuggestion;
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

    return Material(
      elevation: 12.0,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(16.0),
      color: theme.cardColor,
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
                padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding, vertical: 12.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6.0),
                      decoration: BoxDecoration(
                        color: AppColors.primaryAction.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.add_rounded, color: AppColors.primaryAction, size: geometry.iconSize * 0.9),
                    ),
                    SizedBox(width: geometry.interElementGap),
                    Expanded(
                      child: Text(
                        'Add "$query"',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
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
              Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.5)),
            ...suggestions.map((item) {
              return InkWell(
                onTap: () => onSuggestion(item),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding, vertical: 12.0),
                  child: Row(
                    children: [
                      Icon(Icons.history_rounded, color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.5), size: geometry.iconSize * 0.9),
                      SizedBox(width: geometry.interElementGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6.0),
                            Row(
                              children: [
                                _MiniBadge(theme: theme, text: item.category, icon: Icons.category_outlined),
                                const SizedBox(width: 8.0),
                                _MiniBadge(theme: theme, text: item.store, icon: Icons.storefront_outlined),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.north_west_rounded, color: theme.dividerColor, size: geometry.iconSize * 0.7),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final ThemeData theme;
  final String text;
  final IconData icon;

  const _MiniBadge({required this.theme, required this.text, required this.icon});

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
          Text(text, style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
