import 'package:aedify/features/workout_execution/presentation/widgets/workout_duration_timer.dart';
import 'package:aedify/features/workout_execution/presentation/workout_runner_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Where an exercise sits in the session, for the header progress strip.
enum WorkoutRunnerProgressState { done, current, todo }

/// Session chrome: minimise, workout name + elapsed clock, finish, and a
/// segmented per-exercise progress strip.
class WorkoutRunnerHeader extends StatelessWidget {
  const WorkoutRunnerHeader({
    super.key,
    required this.workoutTitle,
    required this.workoutStartedAt,
    required this.isPaused,
    required this.onClose,
    required this.onFinish,
    required this.progress,
    this.pausedDurationSeconds,
  });

  final String workoutTitle;
  final DateTime workoutStartedAt;
  final bool isPaused;
  final VoidCallback onClose;
  final VoidCallback? onFinish;
  final List<WorkoutRunnerProgressState> progress;
  final int? pausedDurationSeconds;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final stacked =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
            AppFontSizes.sm * AppWorkoutRunnerTokens.largeTextBreakpoint ||
        MediaQuery.sizeOf(context).width <
            AppWorkoutRunnerTokens.stackedHeaderBreakpoint;
    final titles = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          workoutTitle,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.labelSm.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w400,
          ),
        ),
        AppWhiteSpace.hXxs,
        WorkoutDurationTimer(
          startedAt: workoutStartedAt,
          isPaused: isPaused,
          pausedDurationSeconds: pausedDurationSeconds,
          style: AppTextStyles.headlineMd.copyWith(
            color: colors.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
    return ColoredBox(
      key: const ValueKey<String>('workout_runner_header'),
      color: colors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppWorkoutRunnerTokens.horizontalPadding,
            vertical: AppSpacing.controlGap,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stacked) ...[
                Row(
                  children: [
                    _MinimiseButton(onPressed: onClose),
                    const Spacer(),
                    _FinishButton(onPressed: onFinish),
                  ],
                ),
                AppWhiteSpace.hSm,
                titles,
              ] else
                Row(
                  children: [
                    _MinimiseButton(onPressed: onClose),
                    AppWhiteSpace.wControlGap,
                    Expanded(child: titles),
                    AppWhiteSpace.wControlGap,
                    _FinishButton(onPressed: onFinish),
                  ],
                ),
              if (progress.isNotEmpty) ...[
                AppWhiteSpace.hRoomy,
                _ProgressStrip(progress: progress),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MinimiseButton extends StatelessWidget {
  const _MinimiseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey<String>('workout_runner_close_button'),
    tooltip: WorkoutRunnerStrings.minimiseWorkout,
    onPressed: onPressed,
    constraints: const BoxConstraints(
      minWidth: AppWorkoutRunnerTokens.headerControlSize,
      minHeight: AppWorkoutRunnerTokens.headerControlSize,
    ),
    style: IconButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      shape: const CircleBorder(),
    ),
    icon: SvgPicture.asset(
      OutlinedSvgAssets.chevronDown,
      width: AppSizing.iconSm,
      height: AppSizing.iconSm,
      colorFilter: ColorFilter.mode(
        context.colorScheme.onSurface,
        BlendMode.srcIn,
      ),
    ),
  );
}

class _FinishButton extends StatelessWidget {
  const _FinishButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final hero = context.semanticColors.hero;
    final onHero = context.semanticColors.onHero;
    return FilledButton(
      key: const ValueKey<String>('workout_runner_finish'),
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: hero,
        foregroundColor: onHero,
        disabledBackgroundColor: context.semanticColors.surface2,
        disabledForegroundColor: context.colorScheme.onSurfaceVariant,
        minimumSize: const Size(
          AppWorkoutRunnerTokens.headerControlSize,
          AppWorkoutRunnerTokens.headerControlSize,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppWorkoutRunnerTokens.headerFinishPadding,
        ),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.labelMd,
      ),
      child: const Text(AppStrings.finish),
    );
  }
}

class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({required this.progress});

  final List<WorkoutRunnerProgressState> progress;

  @override
  Widget build(BuildContext context) {
    final current = progress.indexOf(WorkoutRunnerProgressState.current);
    final position = current < 0
        ? progress.where((p) => p == WorkoutRunnerProgressState.done).length
        : current + 1;
    return Semantics(
      label: WorkoutRunnerStrings.exerciseProgress(position, progress.length),
      child: ExcludeSemantics(
        child: Row(
          key: const ValueKey<String>('workout_runner_progress_strip'),
          children: [
            for (final entry in progress.indexed) ...[
              if (entry.$1 > 0) AppWhiteSpace.wXs,
              Expanded(
                child: Container(
                  height: AppWorkoutRunnerTokens.progressSegmentHeight,
                  decoration: BoxDecoration(
                    color: switch (entry.$2) {
                      WorkoutRunnerProgressState.done =>
                        context.semanticColors.blueText,
                      WorkoutRunnerProgressState.current =>
                        context.colorScheme.primary,
                      WorkoutRunnerProgressState.todo =>
                        context.semanticColors.surface2,
                    },
                    borderRadius: BorderRadius.circular(AppRadius.xxs),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
