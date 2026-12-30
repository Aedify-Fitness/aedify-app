import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/svg_assets_solid.dart';
import 'package:aedify/shared/theme/app_durations.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/app_bottom_navigation_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

class _BottomNavItemData {
  const _BottomNavItemData({
    required this.label,
    required this.iconAsset,
    required this.selectedIconAsset,
  });

  final String label;
  final String iconAsset;
  final String selectedIconAsset;

  static const items = [
    _BottomNavItemData(
      label: AppStrings.home,
      iconAsset: OutlinedSvgAssets.home,
      selectedIconAsset: SolidSvgAssets.home,
    ),
    _BottomNavItemData(
      label: AppStrings.navLibrary,
      iconAsset: OutlinedSvgAssets.bookOpen,
      selectedIconAsset: SolidSvgAssets.bookOpen,
    ),
    _BottomNavItemData(
      label: AppStrings.navPlan,
      iconAsset: OutlinedSvgAssets.calendar,
      selectedIconAsset: SolidSvgAssets.calendar,
    ),
    _BottomNavItemData(
      label: AppStrings.navAi,
      iconAsset: OutlinedSvgAssets.sparkles,
      selectedIconAsset: SolidSvgAssets.sparkles,
    ),
    _BottomNavItemData(
      label: AppStrings.navStats,
      iconAsset: OutlinedSvgAssets.chartBar,
      selectedIconAsset: SolidSvgAssets.chartBar,
    ),
  ];
}

/// App shell with the docked v2 tab bar: surface fill, top hairline, and a
/// 56×32 accent pill behind the active tab's icon. Labels always show.
class BottomNavShell extends StatelessWidget {
  const BottomNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey<String>('bottom_navigation_shell_scaffold'),
      body: AppBottomNavigationScope(
        bottomViewPadding: MediaQuery.viewPaddingOf(context).bottom,
        child: navigationShell,
      ),
      bottomNavigationBar: _DockedNavigationBar(
        currentIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}

class _DockedNavigationBar extends StatelessWidget {
  const _DockedNavigationBar({
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey<String>('bottom_navigation_surface'),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(
            color: context.semanticColors.line,
            width: AppBottomNavigationTokens.borderWidth,
          ),
        ),
      ),
      child: NavigationBar(
        key: const ValueKey<String>('bottom_navigation_bar'),
        height: AppBottomNavigationTokens.height,
        backgroundColor: Colors.transparent,
        animationDuration: AppDurations.navigationSelection,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelPadding: const EdgeInsets.only(
          top: AppBottomNavigationTokens.labelGap,
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        selectedIndex: currentIndex,
        onDestinationSelected: onDestinationSelected,
        destinations: [
          for (final item in _BottomNavItemData.items)
            NavigationDestination(
              icon: _NavIcon(asset: item.iconAsset),
              selectedIcon: _NavIcon(asset: item.selectedIconAsset),
              label: item.label,
            ),
        ],
      ),
    );
  }
}

/// SVG icon tinted by the destination's [IconTheme] (theme-resolved for the
/// selected and unselected states).
class _NavIcon extends StatelessWidget {
  const _NavIcon({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    final color =
        IconTheme.of(context).color ?? context.colorScheme.onSurfaceVariant;
    return SvgPicture.asset(
      asset,
      width: AppSizing.iconSm,
      height: AppSizing.iconSm,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
