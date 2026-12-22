import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/domain/programme_workout_detail_view_data.dart';
import 'package:aedify/features/programmes/presentation/widgets/workout_detail_exercise_flow.dart';
import 'package:aedify/features/programmes/presentation/widgets/workout_detail_style.dart';
import 'package:aedify/features/programmes/presentation/workout_detail_strings.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/workout_detail_button_state.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Reviews a saved or scheduled workout before starting or resuming its session.
class WorkoutDetailScreen extends ConsumerStatefulWidget {
  const WorkoutDetailScreen({
    super.key,
    required this.workoutId,
    this.programId,
  });

  final String workoutId;
  final String? programId;

  @override
  ConsumerState<WorkoutDetailScreen> createState() =>
      _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends ConsumerState<WorkoutDetailScreen> {
  bool _openingRoute = false;

  Future<void> _reload() => ref
      .read(
        AppProviders.workoutDetailControllerProvider((
          programId: widget.programId,
          workoutId: widget.workoutId,
        )).notifier,
      )
      .reload();

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.workout().name);
    }
  }

  Future<void> _openRunner(WorkoutDetailButtonState buttonState) async {
    if (_openingRoute || buttonState == WorkoutDetailButtonState.hidden) return;
    setState(() => _openingRoute = true);
    try {
      if (buttonState == WorkoutDetailButtonState.resume) {
        await context.pushNamed(AppRoutes.workoutRunnerActive().name);
      } else if (widget.programId != null) {
        await context.pushNamed(
          AppRoutes.workoutRunnerProgramWorkout().name,
          pathParameters: {
            'programId': widget.programId!,
            'workoutId': widget.workoutId,
          },
        );
      } else {
        await context.pushNamed(
          AppRoutes.workoutRunnerSavedWorkout().name,
          pathParameters: {'id': widget.workoutId},
        );
      }
      if (mounted) await _reload();
    } finally {
      if (mounted) setState(() => _openingRoute = false);
    }
  }

  Future<void> _openExercise(int exerciseId) async {
    if (_openingRoute) return;
    setState(() => _openingRoute = true);
    try {
      await context.pushNamed(
        AppRoutes.exerciseDetail().name,
        pathParameters: {'id': exerciseId.toString()},
      );
      if (mounted) await _reload();
    } finally {
      if (mounted) setState(() => _openingRoute = false);
    }
  }

  Future<void> _openEditor() async {
    await context.pushNamed(
      AppRoutes.workoutBuilderEdit().name,
      pathParameters: {'id': widget.workoutId},
    );
    if (mounted) await _reload();
  }

  void _openShare() => context.pushNamed(AppRoutes.share().name);

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(
      AppProviders.workoutDetailControllerProvider((
        programId: widget.programId,
        workoutId: widget.workoutId,
      )),
    );
    final detail = detailAsync.asData?.value;
    final canShare = ref
        .watch(AppProviders.featureFlagsProvider)
        .sharingEnabled;
    final showStart =
        detail != null && detail.buttonState != WorkoutDetailButtonState.hidden;

    return Scaffold(
      key: const Key('workout_detail_screen'),
      backgroundColor: context.colorScheme.surface,
      bottomNavigationBar: detail == null || (!showStart && !canShare)
          ? null
          : _WorkoutFooter(
              state: detail.buttonState,
              isBusy: _openingRoute || detailAsync.isLoading,
              onStart: showStart ? () => _openRunner(detail.buttonState) : null,
              onShare: canShare ? _openShare : null,
            ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppWorkoutDetailTokens.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppAccountTokens.pagePadding,
                    right: AppAccountTokens.pagePadding,
                    top: AppAccountTokens.pageTop,
                  ),
                  child: AppPageHeader(
                    key: const Key('workout_detail_header'),
                    title: detail?.workoutName ?? AppStrings.workoutDetail,
                    onBack: _goBack,
                    titleMaxLines: AppWorkoutDetailTokens.titleMaxLines,
                    trailing: detail != null && widget.programId == null
                        ? _EditPill(onPressed: _openEditor)
                        : null,
                  ),
                ),
                Expanded(
                  child: detailAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: AppStrings.loading,
                      ),
                    ),
                    error: (_, _) => _WorkoutMessage(
                      icon: OutlinedSvgAssets.exclamationCircle,
                      message: AppStrings.workoutDetailLoadError,
                      onRetry: _reload,
                    ),
                    data: (detail) => detail == null
                        ? const _WorkoutMessage(
                            icon: OutlinedSvgAssets.informationCircle,
                            message: AppStrings.missingSession,
                          )
                        : RefreshIndicator(
                            onRefresh: _reload,
                            child: ListView(
                              key: const Key('workout_detail_scroll_view'),
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppAccountTokens.pagePadding,
                                vertical: AppAccountTokens.sectionGap,
                              ),
                              children: [
                                _WorkoutOverview(detail: detail),
                                const SizedBox(
                                  height: AppAccountTokens.sectionGap,
                                ),
                                if (detail.exercises.isEmpty)
                                  const _WorkoutMessage(
                                    icon: OutlinedSvgAssets.listBullet,
                                    message: AppStrings.noExercisesInWorkout,
                                  )
                                else
                                  WorkoutDetailExerciseFlow(
                                    key: ValueKey((
                                      widget.programId,
                                      widget.workoutId,
                                    )),
                                    exercises: detail.exercises,
                                    onExerciseTap: _openExercise,
                                  ),
                              ],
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

class _EditPill extends StatelessWidget {
  const _EditPill({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    key: const Key('workout_detail_edit'),
    onPressed: onPressed,
    style: TextButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      foregroundColor: context.colorScheme.onSurface,
      minimumSize: const Size(
        AppWorkoutDetailTokens.headerButton,
        AppWorkoutDetailTokens.headerButton,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppWorkoutDetailTokens.editHorizontal,
      ),
      textStyle: AppTextStyles.bodyMd.copyWith(
        fontWeight: FontWeight.w600,
        inherit: false,
      ),
      shape: const StadiumBorder(),
    ),
    child: const Text(AppStrings.edit),
  );
}

/// Programme context (when opened from a programme) and summary chips.
class _WorkoutOverview extends StatelessWidget {
  const _WorkoutOverview({required this.detail});

  final ProgrammeWorkoutDetailViewData detail;

  @override
  Widget build(BuildContext context) {
    final workingSets = detail.exercises.fold<int>(
      0,
      (sum, exercise) =>
          sum +
          exercise.sets
              .where((set) => set.setType != SetType.warmup.dbValue)
              .length,
    );
    final place = WorkoutDetailStrings.joined([
      detail.programmeName?.trim() ?? '',
      detail.dayLabel.trim(),
    ]);
    return Column(
      key: const Key('workout_detail_hero'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (place.isNotEmpty) ...[
          Text(
            place,
            key: const Key('workout_detail_context'),
            style: AppTextStyles.bodySm.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          AppWhiteSpace.hSm,
        ],
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _SummaryChip(
              label: WorkoutDetailStrings.exercises(detail.exercises.length),
            ),
            if (detail.durationMinutes > 0)
              _SummaryChip(
                label: WorkoutDetailStrings.minutes(detail.durationMinutes),
              ),
            _SummaryChip(label: WorkoutDetailStrings.workingSets(workingSets)),
            if (detail.focusAreas.trim().isNotEmpty)
              _SummaryChip(label: detail.focusAreas.trim()),
          ],
        ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppWorkoutDetailTokens.chipHorizontal,
      vertical: AppWorkoutDetailTokens.chipVertical,
    ),
    decoration: BoxDecoration(
      color: context.semanticColors.surface2,
      borderRadius: BorderRadius.circular(AppWorkoutDetailTokens.chipRadius),
    ),
    child: Text(
      label,
      style: AppTextStyles.labelSm.copyWith(
        color: context.colorScheme.onSurface,
      ),
    ),
  );
}

class _WorkoutFooter extends StatelessWidget {
  const _WorkoutFooter({
    required this.state,
    required this.isBusy,
    required this.onStart,
    required this.onShare,
  });

  final WorkoutDetailButtonState state;
  final bool isBusy;
  final VoidCallback? onStart;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return ColoredBox(
      color: cs.surface,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppWorkoutDetailTokens.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppAccountTokens.pagePadding,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  if (onShare != null)
                    IconButton(
                      key: const Key('workout_detail_share'),
                      tooltip: WorkoutDetailStrings.shareWorkout,
                      onPressed: onShare,
                      style: IconButton.styleFrom(
                        backgroundColor: context.semanticColors.surface2,
                        fixedSize: const Size.square(
                          AppWorkoutDetailTokens.footerButton,
                        ),
                      ),
                      icon: SvgPicture.asset(
                        OutlinedSvgAssets.arrowUpTray,
                        width: AppSizing.iconSm,
                        height: AppSizing.iconSm,
                        colorFilter: ColorFilter.mode(
                          cs.onSurface,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  if (onShare != null && onStart != null)
                    const SizedBox(width: AppSpacing.compact),
                  if (onStart != null)
                    Expanded(
                      child: FilledButton(
                        key: const Key('workout_detail_primary_action'),
                        onPressed: isBusy ? null : onStart,
                        style: FilledButton.styleFrom(
                          backgroundColor: cs.primary,
                          foregroundColor: cs.onPrimary,
                          disabledBackgroundColor:
                              context.semanticColors.surface2,
                          disabledForegroundColor: cs.onSurfaceVariant,
                          minimumSize: const Size.fromHeight(
                            AppWorkoutDetailTokens.footerButton,
                          ),
                          textStyle: AppTextStyles.bodyMd.copyWith(
                            fontSize: AppFontSizes.md,
                            fontWeight: FontWeight.w600,
                            inherit: false,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: isBusy
                            ? SizedBox.square(
                                dimension: AppSizing.iconSm,
                                child: CircularProgressIndicator(
                                  strokeWidth: AppSizing.strokeWidth,
                                  color: cs.onSurfaceVariant,
                                  semanticsLabel: AppStrings.loading,
                                ),
                              )
                            : Text(
                                state == WorkoutDetailButtonState.resume
                                    ? AppStrings.resumeWorkout
                                    : AppStrings.startWorkout,
                                textAlign: TextAlign.center,
                              ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkoutMessage extends StatelessWidget {
  const _WorkoutMessage({
    required this.icon,
    required this.message,
    this.onRetry,
  });

  final String icon;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          SvgPicture.asset(
            icon,
            width: AppSizing.iconXxl,
            height: AppSizing.iconXxl,
            colorFilter: ColorFilter.mode(
              context.colorScheme.onSurfaceVariant,
              BlendMode.srcIn,
            ),
          ),
          AppWhiteSpace.hMd,
          Text(
            message,
            textAlign: TextAlign.center,
            style: WorkoutDetailStyle.body(context),
          ),
          if (onRetry != null) ...[
            AppWhiteSpace.hMd,
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(
                  AppWorkoutDetailTokens.controlSize,
                ),
                foregroundColor: WorkoutDetailStyle.actionForeground(context),
                backgroundColor: WorkoutDetailStyle.actionFill(context),
                textStyle: WorkoutDetailStyle.label(
                  context,
                ).copyWith(inherit: false),
              ),
              child: const Text(AppStrings.retry),
            ),
          ],
        ],
      ),
    );
  }
}
