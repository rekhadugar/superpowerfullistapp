import 'package:flutter/material.dart';

import '../engine/page_slide.dart';

export '../engine/page_slide.dart';

/// Slides the new page in and the page under it out, the same full-screen
/// move as the list and the selection page.
class SlidePageRoute<T> extends PageRouteBuilder<T> {
  final PageSlide slide;

  SlidePageRoute({
    required WidgetBuilder builder,
    required PageSlide slide,
  }) : slide = slide,
       super(
          transitionDuration: pageSlideDuration,
          reverseTransitionDuration: pageSlideDuration,
          pageBuilder: (context, animation, secondaryAnimation) => builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return buildPageSlide(
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              enter: slide.enter,
              child: child,
            );
          },
        ) {
    PageSlideCurrent.value = slide;
  }
}

class PageSlideObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is SlidePageRoute) PageSlideCurrent.value = route.slide;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is SlidePageRoute) PageSlideCurrent.value = route.slide;
  }
}

class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = route is SlidePageRoute ? (route as SlidePageRoute).slide.enter : Offset.zero;
    return buildPageSlide(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      enter: enter,
      child: child,
    );
  }
}

Widget buildPageSlide({
  required Animation<double> animation,
  required Animation<double> secondaryAnimation,
  required Offset enter,
  required Widget child,
}) {
  final motion = CurveTween(curve: Curves.easeOutCubic);
  return SlideTransition(
    position: Tween<Offset>(begin: Offset.zero, end: PageSlideCurrent.value.exit).chain(motion).animate(secondaryAnimation),
    child: SlideTransition(
      position: Tween<Offset>(begin: enter, end: Offset.zero).chain(motion).animate(animation),
      child: child,
    ),
  );
}
