import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

class ActionToast {
  static void show(BuildContext context, String message, VoidCallback? onUndo) {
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
                    style: TextStyle(color: theme.colorScheme.onInverseSurface, fontWeight: FontWeight.bold),
                  ),
                ),
                if (onUndo != null)
                  TextButton(
                    onPressed: () {
                      messenger.hideCurrentSnackBar();
                      onUndo();
                    },
                    child: const Text('Undo', style: TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
