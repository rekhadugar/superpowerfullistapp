import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Renders up to 3 overlapping profile avatars, with a +X indicator for overflow.
class SharedAvatars extends StatelessWidget {
  final Map<String, String> profiles;
  final String currentUserId;
  final double radius;

  const SharedAvatars({
    super.key,
    required this.profiles,
    required this.currentUserId,
    this.radius = 12.0,
  });

  @override
  Widget build(BuildContext context) {
    // Filter out the current user so we only show who else has access
    final otherUsers = profiles.entries
        .where((e) => e.key != currentUserId)
        .map((e) => e.value)
        .toList();

    if (otherUsers.isEmpty) return const SizedBox.shrink();

    final displayUsers = otherUsers.take(3).toList();
    final extraCount = otherUsers.length - 3;

    return SizedBox(
      width: (displayUsers.length * radius * 1.4) + (extraCount > 0 ? radius * 2.2 : 0),
      height: radius * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (int i = 0; i < displayUsers.length; i++)
            Positioned(
              left: i * radius * 1.4,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).cardColor, width: 2.0),
                ),
                child: CircleAvatar(
                  radius: radius - 2, // Adjust for border
                  backgroundColor: AppColors.primaryAction,
                  child: Text(
                    displayUsers[i].isNotEmpty ? displayUsers[i][0].toUpperCase() : '?',
                    style: TextStyle(
                      fontSize: radius * 0.8,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          if (extraCount > 0)
            Positioned(
              left: displayUsers.length * radius * 1.4,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).cardColor, width: 2.0),
                ),
                child: CircleAvatar(
                  radius: radius - 2,
                  backgroundColor: Theme.of(context).hintColor.withValues(alpha: 0.2),
                  child: Text(
                    '+$extraCount',
                    style: TextStyle(
                      fontSize: radius * 0.75,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Generates the dynamic "Shared with..." text for the bottom of the list.
class SharedListNotation extends StatelessWidget {
  final Map<String, String> profiles;
  final String currentUserId;

  const SharedListNotation({
    super.key,
    required this.profiles,
    required this.currentUserId,
  });

  String _buildSharedText(List<String> names) {
    if (names.isEmpty) return '';
    if (names.length == 1) return 'Shared with ${names.first}';
    if (names.length == 2) return 'Shared with ${names[0]} and ${names[1]}';
    final allButLast = names.sublist(0, names.length - 1).join(', ');
    return 'Shared with $allButLast, and ${names.last}';
  }

  @override
  Widget build(BuildContext context) {
    final otherUsers = profiles.entries
        .where((e) => e.key != currentUserId)
        .map((e) => e.value)
        .toList();

    if (otherUsers.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_alt_outlined, size: 16, color: theme.hintColor),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              _buildSharedText(otherUsers),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.hintColor,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}