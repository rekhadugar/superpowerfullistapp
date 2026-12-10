import 'package:flutter/material.dart';
import 'package:listicle_v2/screens/sign_in_screen.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';
import '../services/auth_service.dart';
import '../theme/app_constants.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/slide_page_route.dart';

class GlobalSettingsScreen extends StatelessWidget {
  const GlobalSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const PageTitleBar(title: 'Settings'),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppConstants.sectionHeaderHorizontalPadding),
        children: [
          const SizedBox(height: 8),

          const PageSectionLabel('Account'),
          const GoogleAccountLinkTile(),
          const SizedBox(height: 16),
          const Divider(height: 1, thickness: 1),

          const SizedBox(height: 8),

          // --- ORGANIZATION SECTION ---
          const PageSectionLabel('Data & Organization'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppColors.primaryAction.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.tune_rounded, color: AppColors.primaryAction),
            ),
            title: Text('Organize Lists', style: theme.textTheme.titleMedium),
            subtitle: Text('Manage taxonomies, groups, and sorting', style: theme.textTheme.bodyMedium),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            onTap: () {
              Navigator.push(context, SlidePageRoute(builder: (_) => const SettingsScreen(), slide: PageSlide.fromRight));
            },
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, thickness: 1),

          // --- APPEARANCE SECTION ---
          const SizedBox(height: 8),
          const PageSectionLabel('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // FIXED: Wrapped in Expanded to prevent right-side overflow on large scales
                    Expanded(
                      child: Text(
                        'Global App Scale',
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text('${(themeProvider.textScaleMultiplier * 100).toInt()}%', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction)),
                  ],
                ),
                const SizedBox(height: 8),
                Slider(
                  value: themeProvider.textScaleMultiplier,
                  min: 0.5,
                  max: 1.5, // FIXED: Capped max at 1.5
                  divisions: 10, // Smoother stepping for the smaller range
                  activeColor: AppColors.primaryAction,
                  inactiveColor: AppColors.primaryAction.withValues(alpha: 0.2),
                  onChanged: (val) => themeProvider.setFluidScale(val),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Text('Adjusts text, margins, and component geometry globally.', style: theme.textTheme.labelSmall),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, thickness: 1),

          // --- ABOUT SECTION ---
          const SizedBox(height: 8),
          const PageSectionLabel('About'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline_rounded, color: Colors.grey),
            title: Text('Version', style: theme.textTheme.titleMedium),
            subtitle: Text('2.2.0 (Fluid UI Beta)', style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

// --- SELF MANAGING ACCOUNT LINK TILE ---
class GoogleAccountLinkTile extends StatefulWidget {
  const GoogleAccountLinkTile({super.key});

  @override
  State<GoogleAccountLinkTile> createState() => _GoogleAccountLinkTileState();
}

class _GoogleAccountLinkTileState extends State<GoogleAccountLinkTile> {
  bool _isLoading = false;

  Future<void> _linkAccount() async {
    setState(() => _isLoading = true);
    final user = await AuthService.signInWithGoogle();

    if (mounted) {
      setState(() => _isLoading = false); // Stop the spinner

      if (user != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account successfully secured!')),
        );
      } else {
        // If it returns null, it failed (usually because the Google account is already used)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to link. That Google account may already be tied to another user.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _signOut() async {
    setState(() => _isLoading = true);
    await AuthService.signOut();

    if (mounted) {
      // Wipe the navigation stack and send them back to the brand new Sign-In Screen
      Navigator.of(context).pushAndRemoveUntil(
        SlidePageRoute(builder: (_) => const SignInScreen(), slide: PageSlide.fromTop),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAnon = AuthService.isAnonymous;
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.account_circle, size: 36, color: AppColors.primaryAction),
      title: Text(isAnon ? 'Link Google Account' : 'Google Account Linked', style: theme.textTheme.titleMedium),
      subtitle: Text(isAnon ? 'Secure your lists in the cloud' : 'Your data is safely backed up', style: theme.textTheme.bodyMedium),
      trailing: _isLoading
          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
          : isAnon
          ? TextButton(
        onPressed: _linkAccount,
        child: Text('Link', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction)),
      )
          : TextButton(
        onPressed: _signOut,
        child: Text('Sign Out', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.destructiveAction)),
      ),
    );
  }
}