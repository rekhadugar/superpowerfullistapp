import 'package:flutter/material.dart';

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

          return Container(
            height: AppConstants.editFieldHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppConstants.editFieldHorizontalPadding),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(AppConstants.editFieldRadius),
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
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: isActive ? 11.0 : 16.0,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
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
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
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

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.editChipHorizontalPadding,
          vertical: AppConstants.editChipVerticalPadding,
        ),
        decoration: BoxDecoration(
          color: isFlashing
              ? AppColors.successAction.withValues(alpha: 0.8)
              : isSelected
                  ? AppColors.primaryAction
                  : (isAction ? Colors.transparent : theme.cardColor),
          border: isAction ? Border.all(color: AppColors.primaryAction.withValues(alpha: 0.5)) : null,
          borderRadius: BorderRadius.circular(AppConstants.editChipRadius),
        ),
        child: Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: (isSelected || isFlashing) ? Colors.white : (isAction ? AppColors.primaryAction : theme.textTheme.bodyMedium?.color),
            fontWeight: FontWeight.bold,
          ),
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
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.primaryAction,
            fontWeight: FontWeight.bold,
            fontSize: AppConstants.editSuggestionChipFontSize,
          ),
        ),
      ),
    );
  }
}
