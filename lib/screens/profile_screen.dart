import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../engine/appearance.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/google_link_row.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/slide_page_route.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import 'package:provider/provider.dart';
import '../providers/list_provider.dart';
import '../providers/theme_provider.dart';
import 'settings_screen.dart';
import 'completed_items_screen.dart';
import 'sign_in_screen.dart';

class ProfileScreen extends StatefulWidget {
  /// The Lists gear pushes this page. The Profile tab does not show a back control.
  final bool showBack;

  const ProfileScreen({super.key, this.showBack = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature is coming in a future update!', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
        backgroundColor: AppColors.primaryAction,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // NEW: Real-time listener for pending invitations
  Widget _buildInvitationsSection(ThemeData theme) {
    final uid = AuthService.currentUserId;
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('invitations')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final invites = snapshot.data!.docs;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageSectionLabel('Pending invitations (${invites.length})'),
            _buildCardGroup(
              theme: theme,
              children: invites.asMap().entries.map((entry) {
                final index = entry.key;
                final doc = entry.value;
                final data = doc.data() as Map<String, dynamic>;
                final listName = data['listName'] ?? 'A List';
                final listId = data['listId'];

                return Column(
                  children: [
                    if (index > 0) const Divider(height: 1, indent: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAction.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.mail_outline, color: AppColors.primaryAction),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Invitation to join',
                                  style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
                                ),
                                Text(
                                  listName,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.close, color: AppColors.destructiveAction),
                                tooltip: 'Decline',
                                onPressed: () async {
                                  // Simply delete the invitation document
                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(uid)
                                      .collection('invitations')
                                      .doc(doc.id)
                                      .delete();
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.check, color: AppColors.successAction),
                                tooltip: 'Accept',
                                onPressed: () async {
                                  if (listId != null) {
                                    final currentUser = FirebaseAuth.instance.currentUser;
                                    final displayName = currentUser?.displayName ?? 'Joined User';

                                    // FIXED: Append user to editors AND inject their profile into the map
                                    await FirebaseFirestore.instance
                                        .collection('lists')
                                        .doc(listId)
                                        .update({
                                      'editors': FieldValue.arrayUnion([uid]),
                                      'editorProfiles.$uid': displayName,
                                      'updatedAt': DateTime.now().toIso8601String(),
                                    });
                                  }

                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(uid)
                                      .collection('invitations')
                                      .doc(doc.id)
                                      .delete();
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  Future<void> _signOut() async {
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      SlidePageRoute(builder: (_) => const SignInScreen(), slide: PageSlide.fromTop),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preferences = context.watch<ThemeProvider>();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: PageTitleBar(title: 'Settings', implyBack: widget.showBack),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          left: AppConstants.sectionHeaderHorizontalPadding,
          right: AppConstants.sectionHeaderHorizontalPadding,
          top: 8,
          bottom: MediaQuery.of(context).padding.bottom +
              AppConstants.navBarHeight +
              AppConstants.navBarFloatGap +
              24,
        ),
        children: [
          const PageSectionLabel('Profile settings'),
          _buildCardGroup(
            theme: theme,
            children: [
              _buildProfileCard(theme),
              if (AuthService.isAnonymous) ...[
                const Divider(height: 1, indent: 56),
                GoogleLinkRow(onLinked: () => setState(() {})),
              ],
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.cloud_sync_outlined, title: 'Cloud Sync', onTap: () => _showComingSoon('Cloud Sync')),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.download_outlined, title: 'Export Data', onTap: () => _showComingSoon('Data Export')),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.logout_rounded, title: 'Sign Out', color: AppColors.destructiveAction, onTap: _signOut),
            ],
          ),
          const SizedBox(height: 24),

          // NEW: Injects the pending invitations section right below the profile card
          _buildInvitationsSection(theme),
          const SizedBox(height: 32),

          const PageSectionLabel('App settings'),
          _buildCardGroup(
            theme: theme,
            children: [
              _appearanceChoices(theme, preferences.appearance),
              const Divider(height: 1),
              _textScale(theme, preferences),
              const Divider(height: 1, indent: 56),
              _buildSwitchTile(
                theme,
                icon: Icons.vibration_rounded,
                title: 'Haptic Feedback',
                value: preferences.hapticsEnabled,
                onChanged: preferences.setHapticsEnabled,
              ),
              const Divider(height: 1, indent: 56),
              _buildInfoTile(
                theme,
                icon: Icons.notifications_none_rounded,
                title: 'Notifications',
                subtitle: 'Alerts arrive with sharing.',
              ),
            ],
          ),

          const SizedBox(height: 24),
          const PageSectionLabel('List settings'),
          _buildCardGroup(
            theme: theme,
            children: [
              _buildActionTile(theme, icon: Icons.account_tree_outlined, title: 'Organize List Categories', trailingText: 'Custom Types', onTap: () => Navigator.push(context, SlidePageRoute(builder: (_) => const SettingsScreen(), slide: PageSlide.fromRight))),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.sort_rounded, title: 'Default Sort Mode', trailingText: 'By Store', onTap: () => _showComingSoon('Global Sort Options')),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.history_rounded, title: 'Recent Items', trailingText: 'View', onTap: () => Navigator.push(context, SlidePageRoute(builder: (_) => const CompletedItemsScreen(), slide: PageSlide.fromRight))),
              const Divider(height: 1, indent: 56),
              _buildSwitchTile(theme, icon: Icons.compress_rounded, title: 'Compact List Layout', value: context.watch<ListProvider>().isCompactView, onChanged: (v) => context.read<ListProvider>().toggleCompactView()),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.flash_on_rounded, title: 'Quick Add Defaults', onTap: () => _showComingSoon('Quick Add Defaults')),
            ],
          ),

          const SizedBox(height: 24),
          const PageSectionLabel('Legal'),
          _buildCardGroup(
            theme: theme,
            children: [
              _buildActionTile(theme, icon: Icons.privacy_tip_outlined, title: 'Privacy Policy', onTap: () => _showComingSoon('Privacy Policy')),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.gavel_rounded, title: 'Terms of Service', onTap: () => _showComingSoon('Terms of Service')),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.code_rounded, title: 'Open Source Licenses', onTap: () => _showComingSoon('OS Licenses')),
            ],
          ),

          const SizedBox(height: 32),
          Center(
            child: Column(
              children: [
                Text(
                  'Listicle',
                  style: theme.textTheme.titleMedium?.copyWith(color: theme.hintColor),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version 2.2.0',
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor.withValues(alpha: 0.6)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardGroup({required ThemeData theme, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppConstants.surfaceRadius),
        boxShadow: AppSurfaces.card(theme.brightness),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildProfileCard(ThemeData theme) {
    // Fetch the active Google user data
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'Listicle User';
    final email = user?.email ?? 'No email associated';
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';
    final photoUrl = user?.photoURL;

    return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primaryAction.withValues(alpha: 0.15),
              backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
              child: photoUrl == null
                  ? Text(
                initial,
                style: theme.textTheme.titleLarge?.copyWith(color: AppColors.primaryAction),
              )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }

  Widget _appearanceChoices(ThemeData theme, AppearanceChoice selected) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          for (final choice in AppearanceChoice.values) ...[
            if (choice != AppearanceChoice.values.first) const SizedBox(width: 8),
            Expanded(child: _appearanceChoice(theme, choice, selected)),
          ],
        ],
      ),
    );
  }

  Widget _appearanceChoice(ThemeData theme, AppearanceChoice choice, AppearanceChoice selected) {
    final on = choice == selected;
    return Material(
      color: on ? AppColors.primaryAction : theme.cardColor,
      borderRadius: BorderRadius.circular(AppConstants.editChipRadius),
      child: InkWell(
        onTap: () => context.read<ThemeProvider>().setAppearance(choice),
        borderRadius: BorderRadius.circular(AppConstants.editChipRadius),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.editChipRadius),
            border: Border.all(color: on ? AppColors.primaryAction : theme.dividerColor),
          ),
          child: Text(
            appearanceLabel(choice),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: on ? Colors.white : theme.textTheme.bodyMedium?.color,
            ),
          ),
        ),
      ),
    );
  }

  Widget _textScale(ThemeData theme, ThemeProvider preferences) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_size_rounded, size: 24, color: theme.hintColor),
              const SizedBox(width: 16),
              Expanded(child: Text('Text scale', style: theme.textTheme.titleMedium)),
              Text(
                '${(preferences.textScaleMultiplier * 100).toInt()}%',
                style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction),
              ),
            ],
          ),
          Slider(
            value: preferences.textScaleMultiplier,
            min: 0.5,
            max: 1.5,
            divisions: 10,
            activeColor: AppColors.primaryAction,
            inactiveColor: AppColors.primaryAction.withValues(alpha: 0.2),
            onChanged: preferences.setFluidScale,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Text(
              'Adjusts text, margins, and component geometry.',
              style: theme.textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(ThemeData theme, {required IconData icon, required String title, required String subtitle}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 24, color: theme.hintColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(ThemeData theme, {required IconData icon, required String title, String? trailingText, Color? color, required VoidCallback onTap}) {
    final itemColor = color ?? theme.textTheme.bodyLarge?.color;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        child: Row(
          children: [
            Icon(icon, size: 24, color: color ?? theme.hintColor),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: itemColor,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
              ),
              const SizedBox(width: 8),
            ],
            Icon(Icons.chevron_right_rounded, color: theme.dividerColor),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile(ThemeData theme, {required IconData icon, required String title, required bool value, required ValueChanged<bool> onChanged}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 24, color: theme.hintColor),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium,
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primaryAction,
          ),
        ],
      ),
    );
  }
}