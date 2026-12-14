import 'package:flutter/material.dart';

/// The back control used on every screen. The mark is a left chevron.
class AppBackButton extends StatelessWidget {
  final VoidCallback onPressed;
  final double? slotWidth;

  const AppBackButton({
    super.key,
    required this.onPressed,
    this.slotWidth,
  });

  static const IconData icon = Icons.chevron_left;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = slotWidth;
    return IconButton(
      tooltip: 'Back',
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: width == null ? null : BoxConstraints.tightFor(width: width, height: kToolbarHeight),
      icon: Icon(icon, color: theme.textTheme.titleMedium?.color),
    );
  }
}
