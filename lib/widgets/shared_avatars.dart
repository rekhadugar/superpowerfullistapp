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
/// Generates the dynamic "Shared with..." or "Shared by..." text for the bottom of the list.
class SharedListNotation extends StatelessWidget {
  final Map<String, String> profiles;
  final String currentUserId;
  final String ownerId; // NEW: Track who actually owns the list

  const SharedListNotation({
    super.key,
    required this.profiles,
    required this.currentUserId,
    required this.ownerId,
  });

  String _buildSharedText() {
    final isOwner = currentUserId == ownerId;

    if (isOwner) {
      // OWNER VIEW: "Shared with Rekha and Nick"
      final otherUsers = profiles.entries
          .where((e) => e.key != currentUserId)
          .map((e) => e.value)
          .toList();

      if (otherUsers.isEmpty) return '';
      if (otherUsers.length == 1) return 'Shared with ${otherUsers.first}';
      if (otherUsers.length == 2) return 'Shared with ${otherUsers[0]} and ${otherUsers[1]}';

      final allButLast = otherUsers.sublist(0, otherUsers.length - 1).join(', ');
      return 'Shared with $allButLast, and ${otherUsers.last}';
    } else {
      // EDITOR VIEW: "Shared by Dhiraj"
      final ownerName = profiles[ownerId] ?? 'the creator';
      return 'Shared by $ownerName';
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayText = _buildSharedText();
    if (displayText.isEmpty) return const SizedBox.shrink();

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
              displayText,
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