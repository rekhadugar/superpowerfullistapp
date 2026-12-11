import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

class ActionToast {
  static void show(
    BuildContext context,
    String message,
    VoidCallback? onAction, {
    String actionLabel = 'Undo',
  }) {
    final theme = Theme.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        padding: EdgeInsets.zero,
        behavior: SnackBarBehavior.fixed,
        backgroundColor: theme.colorScheme.inverseSurface,
        elevation: 0,
        duration: const Duration(seconds: 3),
        content: SizedBox(
          height: AppConstants.actionToastHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppConstants.actionToastHorizontalPadding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onInverseSurface),
                  ),
                ),
                if (onAction != null)
                  TextButton(
                    onPressed: () {
                      messenger.hideCurrentSnackBar();
                      onAction();
                    },
                    child: Text(actionLabel, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primaryAction)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
