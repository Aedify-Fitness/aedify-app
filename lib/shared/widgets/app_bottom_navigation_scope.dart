import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/material.dart';

/// Marks tab content rendered above Aedify's docked bottom navigation bar.
class AppBottomNavigationScope extends InheritedWidget {
  const AppBottomNavigationScope({
    super.key,
    required super.child,
    this.bottomViewPadding = 0,
  });

  final double bottomViewPadding;

  static double contentClearance(
    BuildContext context, {
    required double fallback,
  }) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppBottomNavigationScope>();
    return scope != null
        ? AppBottomNavigationTokens.baseContentClearance
        : fallback;
  }

  /// The docked bar sits below the tab body, so FABs need no extra lift.
  static double floatingActionButtonLift(BuildContext context) => 0;

  static double contentClearanceWithFloatingActionButton(
    BuildContext context, {
    required double fallback,
  }) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppBottomNavigationScope>();
    return scope != null
        ? AppBottomNavigationTokens.baseContentClearance +
              AppSizing.cardBadge +
              AppSpacing.md
        : fallback;
  }

  @override
  bool updateShouldNotify(AppBottomNavigationScope oldWidget) {
    return bottomViewPadding != oldWidget.bottomViewPadding;
  }
}

/// Adds breathing space between centered shell content and the docked bar.
class AppBottomNavigationContentInset extends StatelessWidget {
  const AppBottomNavigationContentInset({
    super.key,
    required this.child,
    this.fallback = 0,
  });

  final Widget child;
  final double fallback;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: AppBottomNavigationScope.contentClearance(
          context,
          fallback: fallback,
        ),
      ),
      child: child,
    );
  }
}
