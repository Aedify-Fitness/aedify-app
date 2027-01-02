import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/workout_execution/application/log_workout_providers.dart';
import 'package:aedify/features/workout_execution/domain/log_workout_overview.dart';
import 'package:aedify/features/workout_execution/presentation/log_workout_strings.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Chooses how to start a workout (Launch.dc.html): resume or today's
/// programme workout, an empty workout, a saved workout, AI (coming soon) or
/// a repeat of a recent session.
class LogWorkoutScreen extends ConsumerWidget {
  const LogWorkoutScreen({super.key});

  /// Starts or resumes a workout in place of this page, so leaving the
  /// runner returns to where Log a workout was opened from.
  void _start(
    BuildContext context,
    String name, [
    Map<String, String> params = const {},
  ]) => context.pushReplacementNamed(name, pathParameters: params);

  /// Opens a page to choose from, then refreshes on return.
  Future<void> _browse(BuildContext context, WidgetRef ref, String name) async {
    await context.pushNamed(name);
    ref.invalidate(AppProviders.activeWorkoutSessionProvider);
    ref.invalidate(LogWorkoutProviders.overview);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(LogWorkoutProviders.overview);
    final data = overview.asData?.value;
    final aiEnabled = ref.watch(AppProviders.featureFlagsProvider).aiEnabled;
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: ListView(
          key: const ValueKey('log_workout_scroll'),
          padding: const EdgeInsets.only(
            left: AppLogWorkoutTokens.pagePadding,
            right: AppLogWorkoutTokens.pagePadding,
            top: AppSpacing.sm,
            bottom: AppSpacing.xl,
          ),
          children: [
            const AppPageHeader(title: AppStrings.logWorkout),
            const SizedBox(height: AppLogWorkoutTokens.gap),
            if (data?.activeSession case final active?) ...[
              _HeroCard(
                key: const ValueKey('log_workout_resume'),
                eyebrow: LogWorkoutStrings.inProgress,
                title: active.name,
                action: LogWorkoutStrings.resume,
                onTap: () =>
                    _start(context, AppRoutes.workoutRunnerActive().name),
              ),
              const SizedBox(height: AppLogWorkoutTokens.gap),
            ] else if (data?.scheduled case final scheduled?) ...[
              _HeroCard(
                key: const ValueKey('log_workout_scheduled'),
                eyebrow: LogWorkoutStrings.fromProgram,
                title: scheduled.name,
                action: LogWorkoutStrings.startScheduled,
                onTap: () => _start(
                  context,
                  AppRoutes.workoutRunnerProgramWorkout().name,
                  {
                    'programId': scheduled.programId,
                    'workoutId': scheduled.workoutId,
                  },
                ),
              ),
              const SizedBox(height: AppLogWorkoutTokens.gap),
            ],
            _OptionRow(
              key: const ValueKey('log_workout_empty'),
              icon: OutlinedSvgAssets.plus,
              title: LogWorkoutStrings.emptyTitle,
              subtitle: LogWorkoutStrings.emptySubtitle,
              onTap: () =>
                  _start(context, AppRoutes.workoutRunnerStandalone().name),
            ),
            const SizedBox(height: AppLogWorkoutTokens.gap),
            _OptionRow(
              key: const ValueKey('log_workout_saved'),
              icon: OutlinedSvgAssets.bars3BottomLeft,
              title: LogWorkoutStrings.savedTitle,
              subtitle: switch (data?.savedWorkoutCount) {
                final count? => LogWorkoutStrings.templates(count),
                null => LogWorkoutStrings.savedFallback,
              },
              onTap: () =>
                  _browse(context, ref, AppRoutes.savedWorkoutLibrary().name),
            ),
            const SizedBox(height: AppLogWorkoutTokens.gap),
            _OptionRow(
              key: const ValueKey('log_workout_ai'),
              icon: OutlinedSvgAssets.sparkles,
              title: LogWorkoutStrings.aiTitle,
              subtitle: aiEnabled
                  ? LogWorkoutStrings.aiSubtitle
                  : LogWorkoutStrings.aiOff,
              onTap: aiEnabled
                  ? () => _browse(context, ref, AppRoutes.generate().name)
                  : null,
            ),
            if (data != null && data.recent.isNotEmpty) ...[
              const SizedBox(
                height:
                    AppLogWorkoutTokens.gap + AppLogWorkoutTokens.sectionTop,
              ),
              _RecentSection(
                items: data.recent,
                onRepeat: (item) => _start(
                  context,
                  AppRoutes.workoutRunnerRepeat().name,
                  {'sessionId': item.sessionId},
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Dark card: today's programme workout, or the workout in progress.
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.action,
    required this.onTap,
  });

  final String eyebrow;
  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      button: true,
      label: '$eyebrow, $title, $action',
      excludeSemantics: true,
      child: Material(
        color: cs.onSurface,
        borderRadius: BorderRadius.circular(AppLogWorkoutTokens.heroRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppLogWorkoutTokens.heroPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing:
                        AppFontSizes.sm * AppLogWorkoutTokens.heroTracking,
                    color: cs.surface.withValues(
                      alpha: AppLogWorkoutTokens.heroMuted,
                    ),
                  ),
                ),
                const SizedBox(height: AppLogWorkoutTokens.heroGap),
                Text(
                  title,
                  style: AppTextStyles.headlineMd.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.surface,
                  ),
                ),
                const SizedBox(height: AppLogWorkoutTokens.heroGap),
                // Sized to its label, as in the design.
                IntrinsicWidth(
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppLogWorkoutTokens.heroButtonHeight,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppLogWorkoutTokens.heroButtonPadding,
                      vertical: AppSpacing.xs,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(
                        AppLogWorkoutTokens.heroButtonHeight / 2,
                      ),
                    ),
                    child: Text(
                      action,
                      style: AppTextStyles.labelMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A start option: icon tile, title and subtitle, chevron. Without [onTap]
/// it is shown dimmed and cannot be tapped (AI, coming soon).
class _OptionRow extends StatelessWidget {
  const _OptionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final row = Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppLogWorkoutTokens.optionRadius),
        side: BorderSide(color: semantic.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppLogWorkoutTokens.optionPadding),
          child: Row(
            children: [
              Container(
                width: AppLogWorkoutTokens.optionIcon,
                height: AppLogWorkoutTokens.optionIcon,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: semantic.surface2,
                  borderRadius: BorderRadius.circular(
                    AppLogWorkoutTokens.optionIconRadius,
                  ),
                ),
                child: SvgPicture.asset(
                  icon,
                  width: AppLogWorkoutTokens.optionGlyph,
                  height: AppLogWorkoutTokens.optionGlyph,
                  colorFilter: ColorFilter.mode(cs.onSurface, BlendMode.srcIn),
                ),
              ),
              const SizedBox(width: AppLogWorkoutTokens.optionGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyLg.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    AppWhiteSpace.hXxs,
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySm.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                AppWhiteSpace.wSm,
                SvgPicture.asset(
                  OutlinedSvgAssets.chevronRight,
                  width: AppLogWorkoutTokens.chevron,
                  height: AppLogWorkoutTokens.chevron,
                  colorFilter: ColorFilter.mode(
                    cs.onSurfaceVariant,
                    BlendMode.srcIn,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      label: '$title, $subtitle',
      excludeSemantics: true,
      child: onTap == null
          ? Opacity(opacity: AppLogWorkoutTokens.disabledOpacity, child: row)
          : row,
    );
  }
}

class _RecentSection extends StatelessWidget {
  const _RecentSection({required this.items, required this.onRepeat});

  final List<LogWorkoutRecent> items;
  final ValueChanged<LogWorkoutRecent> onRepeat;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            LogWorkoutStrings.recentTitle,
            style: AppTextStyles.titleMd.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
        ),
        for (final item in items) ...[
          const SizedBox(height: AppLogWorkoutTokens.recentGap),
          Container(
            key: ValueKey('log_workout_recent_${item.sessionId}'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppLogWorkoutTokens.recentPaddingH,
              vertical: AppLogWorkoutTokens.recentPaddingV,
            ),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLowest,
              border: Border.all(color: semantic.line),
              borderRadius: BorderRadius.circular(
                AppLogWorkoutTokens.recentRadius,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      Text(
                        LogWorkoutStrings.recentMeta(
                          item.completedAt,
                          item.durationSeconds,
                        ),
                        style: AppTextStyles.bodySm.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AppWhiteSpace.wSm,
                Semantics(
                  label: LogWorkoutStrings.repeatLabel(item.name),
                  button: true,
                  excludeSemantics: true,
                  child: FilledButton(
                    key: ValueKey('log_workout_repeat_${item.sessionId}'),
                    onPressed: () => onRepeat(item),
                    style: FilledButton.styleFrom(
                      backgroundColor: semantic.surface2,
                      foregroundColor: cs.onSurface,
                      minimumSize: const Size(
                        AppSizing.minTouchTarget,
                        AppLogWorkoutTokens.repeatHeight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppLogWorkoutTokens.repeatPadding,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: AppTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text(LogWorkoutStrings.repeat),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
