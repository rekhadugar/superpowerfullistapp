import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/dictionary_uploader.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import 'package:provider/provider.dart';
import '../providers/list_provider.dart';
import 'settings_screen.dart';
import 'completed_items_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Local state for interactive mock switches
  bool _hapticEnabled = true;
  bool _badgeEnabled = false;
  // Compact layout state is now handled dynamically by ListProvider

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature is coming in a future update!', style: const TextStyle(fontWeight: FontWeight.bold)),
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
            _buildSectionHeader(theme, 'PENDING INVITATIONS (${invites.length})'),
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
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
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
                                      'editorProfiles.$uid': displayName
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Settings',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 48),
        children: [
          _buildSectionHeader(theme, 'PROFILE SETTINGS'),
          _buildCardGroup(
            theme: theme,
            children: [
              _buildProfileCard(theme),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.cloud_sync_outlined, title: 'Cloud Sync', onTap: () => _showComingSoon('Cloud Sync')),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.download_outlined, title: 'Export Data', onTap: () => _showComingSoon('Data Export')),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.logout_rounded, title: 'Sign Out', color: AppColors.destructiveAction, onTap: () async {
                await FirebaseAuth.instance.signOut();
                // Pop the navigation stack completely to trigger the Auth Gate
                if (context.mounted) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              }),
            ],
          ),
          const SizedBox(height: 24),

          // NEW: Injects the pending invitations section right below the profile card
          _buildInvitationsSection(theme),

          // --- TEMPORARY DATABASE UPLOADER ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.cloud_upload),
              label: const Text('UPLOAD GLOBAL DICTIONARY'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () async {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Upload started! Check terminal logs.')),
                );
                await DictionaryUploader.uploadDictionary();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Upload Complete! 🎉')),
                );
              },
            ),
          ),
          const SizedBox(height: 32),

          _buildSectionHeader(theme, 'APP SETTINGS'),
          _buildCardGroup(
            theme: theme,
            children: [
              _buildActionTile(theme, icon: Icons.dark_mode_outlined, title: 'Appearance', trailingText: 'System', onTap: () => _showComingSoon('Theme Engine')),
              const Divider(height: 1, indent: 56),
              _buildSwitchTile(theme, icon: Icons.vibration_rounded, title: 'Haptic Feedback', value: _hapticEnabled, onChanged: (v) => setState(() => _hapticEnabled = v)),
              const Divider(height: 1, indent: 56),
              _buildSwitchTile(theme, icon: Icons.looks_3_outlined, title: 'App Icon Badge', value: _badgeEnabled, onChanged: (v) => setState(() => _badgeEnabled = v)),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.notifications_none_rounded, title: 'Notifications', onTap: () => _showComingSoon('Notifications')),
            ],
          ),

          const SizedBox(height: 24),
          _buildSectionHeader(theme, 'LIST SETTINGS'),
          _buildCardGroup(
            theme: theme,
            children: [
              _buildActionTile(theme, icon: Icons.account_tree_outlined, title: 'Organize List Categories', trailingText: 'Custom Types', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.sort_rounded, title: 'Default Sort Mode', trailingText: 'By Store', onTap: () => _showComingSoon('Global Sort Options')),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.history_rounded, title: 'Completed Items', trailingText: 'View Archive', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompletedItemsScreen()))),
              const Divider(height: 1, indent: 56),
              _buildSwitchTile(theme, icon: Icons.compress_rounded, title: 'Compact List Layout', value: context.watch<ListProvider>().isCompactView, onChanged: (v) => context.read<ListProvider>().toggleCompactView()),
              const Divider(height: 1, indent: 56),
              _buildActionTile(theme, icon: Icons.flash_on_rounded, title: 'Quick Add Defaults', onTap: () => _showComingSoon('Quick Add Defaults')),
            ],
          ),

          const SizedBox(height: 24),
          _buildSectionHeader(theme, 'LEGAL'),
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
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.hintColor),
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

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8),
      child: Text(
        title,
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.hintColor.withValues(alpha: 0.8),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCardGroup({required ThemeData theme, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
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

    return InkWell(
      onTap: () => _showComingSoon('Account Management'),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: Padding(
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
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primaryAction),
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
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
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
            Icon(Icons.chevron_right_rounded, color: theme.dividerColor),
          ],
        ),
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
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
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
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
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