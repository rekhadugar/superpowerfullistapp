import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

class ActionToast {
  static void show(
    BuildContext context,
    String message,
    VoidCallback? onAction, {
    String actionLabel = 'Undo',
    String? detail,
    Duration duration = const Duration(seconds: 3),
    DismissDirection dismissDirection = DismissDirection.down,
  }) {
    final theme = Theme.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final onInverse = theme.colorScheme.onInverseSurface;
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        padding: EdgeInsets.zero,
        behavior: SnackBarBehavior.fixed,
        backgroundColor: theme.colorScheme.inverseSurface,
        elevation: 0,
        duration: duration,
        dismissDirection: dismissDirection,
        content: SizedBox(
          height: detail == null ? AppConstants.actionToastHeight : AppConstants.actionToastHeight + AppConstants.captionFontSize,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppConstants.actionToastHorizontalPadding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(color: onInverse),
                      ),
                      if (detail != null)
                        Text(
                          detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(color: onInverse),
                        ),
                    ],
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
