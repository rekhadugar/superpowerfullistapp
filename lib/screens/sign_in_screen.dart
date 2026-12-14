import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/slide_page_route.dart';
import 'root_navigation_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool _isLoading = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    final user = await AuthService.signInWithGoogle();

    if (user != null && mounted) {
      Navigator.of(context).pushReplacement(
        SlidePageRoute(builder: (_) => const RootNavigationScreen(), slide: PageSlide.fromBottom),
      );
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGuestSignIn() async {
    setState(() => _isLoading = true);
    try {
      await AuthService.signInAnonymously();
    } catch (error) {
      debugPrint('Guest sign-in failed: $error');
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        SlidePageRoute(builder: (_) => const RootNavigationScreen(), slide: PageSlide.fromBottom),
      );
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),

              const Icon(Icons.list_alt_rounded, size: 80, color: AppColors.primaryAction),
              const SizedBox(height: 24),

              TitlePlate(
                child: Center(
                  child: Text(
                    'Welcome to Listicle',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your perfectly synced, fluid lists.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),

              const Spacer(),

              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else ...[
                Material(
                  color: Colors.transparent,
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: AppSurfaces.accent,
                      borderRadius: BorderRadius.circular(AppConstants.surfaceRadius),
                      boxShadow: AppSurfaces.accentLift,
                    ),
                    child: InkWell(
                      onTap: _handleGoogleSignIn,
                      borderRadius: BorderRadius.circular(AppConstants.surfaceRadius),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.g_mobiledata_rounded, size: 32, color: Colors.white),
                            const SizedBox(width: 8),
                            Text('Continue with Google', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _handleGuestSignIn,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                  ),
                  child: Text(
                    'Continue as Guest',
                    style: theme.textTheme.titleMedium?.copyWith(color: theme.textTheme.bodyMedium?.color),
                  ),
                ),
              ],
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}