import 'package:flutter/material.dart';

import '../engine/store_brands.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

class EditFloatingField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final TextInputType? keyboardType;

  const EditFloatingField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => focusNode.requestFocus(),
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: Listenable.merge([controller, focusNode]),
        builder: (context, child) {
          final isActive = controller.text.isNotEmpty || focusNode.hasFocus;

          final borderColor = focusNode.hasFocus ? AppColors.primaryAction : theme.dividerColor;
          return Container(
            height: AppConstants.editFieldHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppConstants.editSheetFieldPadding),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(AppConstants.editFieldRadius),
              border: Border.all(color: borderColor, width: focusNode.hasFocus ? 2 : 1),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  top: isActive ? 8.0 : 22.0,
                  left: 0.0,
                  child: Text(
                    label,
                    style: (isActive ? theme.textTheme.labelSmall : theme.textTheme.titleMedium)?.copyWith(
                      color: theme.hintColor.withValues(alpha: isActive ? 0.8 : 0.4),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 4.0,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    keyboardType: keyboardType,
                    textAlign: TextAlign.left,
                    style: theme.textTheme.titleMedium,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class EditChoiceChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isAction;
  final bool isFlashing;
  final VoidCallback onTap;

  const EditChoiceChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.isAction = false,
    this.isFlashing = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = StoreBrands.match(label);
    final Color fill;
    final Color ink;
    if (isFlashing) {
      fill = AppColors.successAction.withValues(alpha: 0.8);
      ink = Colors.white;
    } else if (brand != null) {
      fill = theme.dividerColor.withValues(alpha: 0.3);
      ink = brand.primary;
    } else if (isSelected) {
      fill = AppColors.primaryAction;
      ink = Colors.white;
    } else if (isAction) {
      fill = Colors.transparent;
      ink = AppColors.primaryAction;
    } else {
      fill = theme.cardColor;
      ink = theme.textTheme.bodyMedium?.color ?? theme.colorScheme.onSurface;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.editChipHorizontalPadding,
          vertical: AppConstants.editChipVerticalPadding,
        ),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(
            color: isAction
                ? AppColors.primaryAction.withValues(alpha: 0.5)
                : (brand != null && isSelected)
                    ? ink
                    : (isSelected || isFlashing)
                        ? fill
                        : theme.dividerColor,
            width: (brand != null && isSelected) ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(AppConstants.editChipRadius),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: ink),
        ),
      ),
    );
  }
}

class EditSuggestionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const EditSuggestionChip({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.editSuggestionChipHorizontalPadding,
          vertical: AppConstants.editSuggestionChipVerticalPadding,
        ),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border.all(color: AppColors.primaryAction.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(AppConstants.editSuggestionChipRadius),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: AppColors.primaryAction),
        ),
      ),
    );
  }
}
