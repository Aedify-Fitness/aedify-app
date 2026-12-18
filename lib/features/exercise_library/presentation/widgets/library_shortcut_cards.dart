import 'package:aedify/features/exercise_library/presentation/library_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// "Browse by muscle" (ink hero) and "Saved workouts" shortcuts, side by
/// side; stacked when text is large.
class LibraryShortcutCards extends StatelessWidget {
  const LibraryShortcutCards({
    super.key,
    required this.onBodymap,
    required this.onSavedWorkouts,
    required this.savedWorkoutCount,
  });

  final VoidCallback? onBodymap;
  final VoidCallback onSavedWorkouts;

  /// Null while the saved workout list loads.
  final int? savedWorkoutCount;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final bodymap = _ShortcutCard(
      key: const ValueKey('exercise_library_bodymap'),
      icon: OutlinedSvgAssets.bodyFigure,
      title: AppStrings.browseByMuscle,
      subtitle: LibraryStrings.tapTheBodyMap,
      background: semantic.hero,
      foreground: semantic.onHero,
      subtitleColor: semantic.onHero.withValues(
        alpha: AppSizing.homeHeroMutedOpacity,
      ),
      onTap: onBodymap,
    );
    final saved = _ShortcutCard(
      key: const ValueKey('library_saved_workouts'),
      icon: OutlinedSvgAssets.listAdd,
      title: LibraryStrings.savedWorkouts,
      subtitle: savedWorkoutCount == null
          ? ''
          : LibraryStrings.templates(savedWorkoutCount!),
      background: cs.surfaceContainerLowest,
      foreground: cs.onSurface,
      subtitleColor: cs.onSurfaceVariant,
      border: semantic.line,
      onTap: onSavedWorkouts,
    );
    final largeText =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
        AppFontSizes.sm * AppLibraryTokens.largeTextBreakpoint;
    if (largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          bodymap,
          const SizedBox(height: AppLibraryTokens.shortcutGap),
          saved,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: bodymap),
          const SizedBox(width: AppLibraryTokens.shortcutGap),
          Expanded(child: saved),
        ],
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.foreground,
    required this.subtitleColor,
    required this.onTap,
    this.border,
  });

  final String icon;
  final String title;
  final String subtitle;
  final Color background;
  final Color foreground;
  final Color subtitleColor;
  final Color? border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppLibraryTokens.shortcutRadius),
        side: border == null ? BorderSide.none : BorderSide(color: border!),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppLibraryTokens.shortcutPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ExcludeSemantics(
                child: SvgPicture.asset(
                  icon,
                  width: AppSizing.iconMd,
                  height: AppSizing.iconMd,
                  colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
                ),
              ),
              const SizedBox(height: AppLibraryTokens.shortcutIconGap),
              Text(
                title,
                style: AppTextStyles.labelMd.copyWith(color: foreground),
              ),
              if (subtitle.isNotEmpty) ...[
                AppWhiteSpace.hXxs,
                Text(
                  subtitle,
                  style: AppTextStyles.labelSm.copyWith(
                    color: subtitleColor,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
