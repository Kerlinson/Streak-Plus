import 'package:flutter/material.dart';
import 'package:streak/core/utils/responsive.dart';

class TodoNoteRoute extends PageRoute<bool> {
  TodoNoteRoute({required this.page});

  final Widget page;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration =>
      desktopLayout ? Duration.zero : const Duration(milliseconds: 320);

  @override
  Duration get reverseTransitionDuration =>
      desktopLayout ? Duration.zero : const Duration(milliseconds: 240);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) =>
      page;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (desktopLayout) return child;
    final eased = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: eased,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(eased),
        child: RepaintBoundary(child: child),
      ),
    );
  }
}
