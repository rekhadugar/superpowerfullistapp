import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';

/// Links an anonymous account to Google. A linked account does not show this row.
class GoogleLinkRow extends StatefulWidget {
  final VoidCallback? onLinked;

  const GoogleLinkRow({super.key, this.onLinked});

  @override
  State<GoogleLinkRow> createState() => _GoogleLinkRowState();
}

class _GoogleLinkRowState extends State<GoogleLinkRow> {
  bool _isLoading = false;

  Future<void> _linkAccount() async {
    setState(() => _isLoading = true);
    final user = await AuthService.signInWithGoogle();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (user != null) {
      widget.onLinked?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account successfully secured!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to link. That Google account may already be tied to another user.'),
          backgroundColor: AppColors.destructiveAction,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.isAnonymous) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return InkWell(
      onTap: _isLoading ? null : _linkAccount,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppConstants.horizontalPadding, vertical: 14),
        child: Row(
          children: [
            const Icon(Icons.account_circle_outlined, size: 24, color: AppColors.primaryAction),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                'Link Google Account',
                style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction),
              ),
            ),
            if (_isLoading)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Text('Link', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction)),
          ],
        ),
      ),
    );
  }
}
