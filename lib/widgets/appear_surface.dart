import 'package:flutter/material.dart';

import '../engine/page_slide.dart';
import '../theme/app_constants.dart';

/// Bottom sheets and dialogs use the same timing as a page slide.
const AnimationStyle sheetMotion = AnimationStyle(
  duration: pageSlideDuration,
  reverseDuration: pageSlideDuration,
);

/// Fades and slides a surface in when it is first built.
///
/// Implicit animations need a previous frame. This one starts at the closed
/// pose so the first appearance still eases.
class AppearSurface extends StatelessWidget {
  final Widget child;

  const AppearSurface({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: pageSlideDuration,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * -AppConstants.appearSlide),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// A title bar that crossfades when the bar itself is replaced.
class ModeTitleBar extends StatelessWidget implements PreferredSizeWidget {
  final PreferredSizeWidget child;

  const ModeTitleBar({super.key, required this.child});

  @override
  Size get preferredSize => child.preferredSize;

  @override
  Widget build(BuildContext context) {
    return ModeSwitch(child: child);
  }
}

/// Crossfades one title or overlay into the next, including the way back.
class ModeSwitch extends StatelessWidget {
  final Widget child;

  const ModeSwitch({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: pageSlideDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.center,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.08),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
