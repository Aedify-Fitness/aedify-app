import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/application/personal_record_providers.dart';
import 'package:aedify/features/lift_log/domain/session_feel.dart';
import 'package:aedify/features/lift_log/domain/workout_history_detail_summary.dart';
import 'package:aedify/features/lift_log/domain/workout_history_detail_view_data.dart';
import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/lift_log/presentation/widgets/history_error_banner.dart';
import 'package:aedify/features/lift_log/presentation/widgets/history_visuals.dart';
import 'package:aedify/features/lift_log/presentation/widgets/workout_history_correction_sheet.dart';
import 'package:aedify/features/lift_log/presentation/widgets/workout_history_exercise_card.dart';
import 'package:aedify/features/lift_log/presentation/widgets/workout_history_superset_group_card.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/features/workout_execution/presentation/session_complete_strings.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_complete_layout.dart';
import 'package:aedify/shared/components/app_empty_state.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/superset_group_summary.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// A completed workout (HistoryDetail.dc.html): date and time range,
/// Duration / Volume / Feel (or Sets) tiles, exercise cards with their sets,
/// and Share (coming soon) / Repeat workout.
class WorkoutHistoryDetailScreen extends ConsumerWidget {
  const WorkoutHistoryDetailScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(
      AppProviders.workoutHistoryDetailControllerProvider(sessionId),
    );
    Widget framed(Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.heroPadding,
            vertical: AppSpacing.sm,
          ),
          child: AppPageHeader(title: AppStrings.workoutHistoryDetails),
        ),
        Expanded(child: child),
      ],
    );

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: asyncState.when(
          loading: () => framed(const _LoadingState()),
          error: (error, stack) =>
              framed(_ErrorState(onRetry: () => _reload(ref))),
          data: (state) {
            if (state.isLoading) return framed(const _LoadingState());
            if (state.errorCode != null) {
              return framed(
                _ErrorState(
                  message: state.errorMessage,
                  onRetry: () => _reload(ref),
                ),
              );
            }
            final detail = state.item;
            if (detail == null) return framed(const _MissingState());
            return _DetailContent(detail: detail);
          },
        ),
      ),
    );
  }

  void _reload(WidgetRef ref) {
    ref
        .read(
          AppProviders.workoutHistoryDetailControllerProvider(
            sessionId,
          ).notifier,
        )
        .reload();
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          AppWhiteSpace.hMd,
          Text(
            AppStrings.loading,
            style: AppTextStyles.bodySm.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry, this.message});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: HistoryErrorBanner(
        message: message ?? AppStrings.workoutHistoryDetailLoadFailed,
        onRetry: onRetry,
      ),
    );
  }
}

class _MissingState extends StatelessWidget {
  const _MissingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: AppEmptyState(
          iconAsset: OutlinedSvgAssets.clock,
          title: AppStrings.missingSession,
        ),
      ),
    );
  }
}

class _DetailContent extends ConsumerWidget {
  const _DetailContent({required this.detail});

  final WorkoutHistoryDetailViewData detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit =
        ref
            .watch(AppProviders.profileControllerProvider)
            .asData
            ?.value
            .profile
            ?.preferredUnits ??
        PreferredUnit.metric;
    final records =
        ref
            .watch(PersonalRecordProviders.recordsProvider(null))
            .asData
            ?.value
            .history ??
        const [];
    final recordExerciseIds = {
      for (final record in records)
        if (record.sessionId == detail.sessionId && !record.isBaseline)
          record.exerciseId,
    };
    final groups = ref
        .watch(AppProviders.workoutHistoryGroupingMapperProvider)
        .buildGroups(detail.exercises);
    final exerciseWidgets = _buildExerciseWidgets(
      context,
      detail.exercises,
      groups,
      recordExerciseIds,
      unit,
    );
    final canCorrect = detail.exercises.any((item) => item.canCorrectLogs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppWorkoutHistoryTokens.maxWidth,
              ),
              child: CustomScrollView(
                key: const Key('workout_history_detail_scroll'),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.heroPadding,
                      right: AppSpacing.heroPadding,
                      top: AppSpacing.sm,
                      bottom: AppSpacing.md,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _SessionHeader(detail: detail, unit: unit),
                    ),
                  ),
                  if (canCorrect)
                    const SliverPadding(
                      padding: EdgeInsets.only(
                        left: AppSpacing.heroPadding,
                        right: AppSpacing.heroPadding,
                        bottom: AppSpacing.sm,
                      ),
                      sliver: SliverToBoxAdapter(child: _CorrectHint()),
                    ),
                  if (exerciseWidgets.isEmpty)
                    const SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.heroPadding,
                        vertical: AppSpacing.xl,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: AppEmptyState(
                          iconAsset: OutlinedSvgAssets.listBullet,
                          title: AppStrings.noExercisesInWorkout,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.only(
                        left: AppSpacing.heroPadding,
                        right: AppSpacing.heroPadding,
                        bottom: AppSpacing.md,
                      ),
                      sliver: SliverList.builder(
                        itemCount: exerciseWidgets.length,
                        itemBuilder: (_, index) => exerciseWidgets[index],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        _DetailActions(sessionId: detail.sessionId),
      ],
    );
  }

  List<Widget> _buildExerciseWidgets(
    BuildContext context,
    List<WorkoutHistoryExerciseItem> exercises,
    List<SupersetGroupSummary> groups,
    Set<int> recordExerciseIds,
    PreferredUnit unit,
  ) {
    final groupedIds = <String>{};
    for (final group in groups) {
      groupedIds.addAll(group.memberIds);
    }

    final widgets = <Widget>[];
    final seenGroups = <String>{};
    for (final exercise in exercises) {
      if (!groupedIds.contains(exercise.id)) {
        widgets.add(
          WorkoutHistoryExerciseCard(
            item: exercise,
            hasRecord: recordExerciseIds.contains(exercise.exerciseId),
            unit: unit,
            onEditSet: exercise.canCorrectLogs
                ? (set) => _editSet(context, set)
                : null,
          ),
        );
        continue;
      }

      final groupId = exercise.supersetGroupId!;
      if (!seenGroups.add(groupId)) continue;
      final group = groups.firstWhere((item) => item.groupId == groupId);
      final groupExercises = group.memberIds
          .map((id) => exercises.firstWhere((item) => item.id == id))
          .toList();
      widgets.add(
        WorkoutHistorySupersetGroupCard(
          group: group,
          exercises: groupExercises,
          recordExerciseIds: recordExerciseIds,
          unit: unit,
          onEditSet: (set) => _editSet(context, set),
        ),
      );
    }
    return widgets;
  }

  Future<void> _editSet(BuildContext context, WorkoutHistorySetItem set) async {
    if (!set.hasCompletedLog) return;
    final exercise = detail.exercises
        .where((item) => item.sets.any((value) => value.id == set.id))
        .firstOrNull;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: context.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => WorkoutHistoryCorrectionSheet(
        sessionId: detail.sessionId,
        item: set,
        exerciseName: exercise?.exerciseName,
      ),
    );
  }
}

class _SessionHeader extends StatelessWidget {
  const _SessionHeader({required this.detail, required this.unit});
  final WorkoutHistoryDetailViewData detail;
  final PreferredUnit unit;

  String _when(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    String time(DateTime value) => localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(value.toLocal()),
      alwaysUse24HourFormat: use24h,
    );
    final start = detail.startedAt.toLocal();
    final date = DateFormat('EEE d MMM').format(start);
    final end = detail.completedAt;
    return end == null
        ? WorkoutHistoryStrings.dateTime(date, time(start))
        : WorkoutHistoryStrings.dateTimeRange(date, time(start), time(end));
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final summary = WorkoutHistoryDetailSummary.of(detail);
    final feel = SessionFeel.fromValue(detail.perceivedDifficulty);
    final seconds = detail.durationSeconds;
    final volume = summary.volumeKg;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: detail.name),
        Padding(
          padding: EdgeInsets.only(
            left: HistoryLayout.largeText(context)
                ? AppSpacing.zero
                : AppWorkoutHistoryTokens.subtitleIndent,
            top: AppSpacing.xxs,
          ),
          child: Text(
            _when(context),
            key: const ValueKey('history_detail_when'),
            style: AppTextStyles.bodyMd.copyWith(
              fontSize: AppFontSizes.sm,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        AppWhiteSpace.hMd,
        SessionCompleteStatTiles(
          key: const ValueKey('history_detail_stats'),
          stats: [
            SessionCompleteStat(
              SessionCompleteStrings.duration,
              seconds == null || seconds <= 0
                  ? AppStrings.onboardingReviewEmptyValue
                  : SessionCompleteFormat.duration(seconds),
            ),
            SessionCompleteStat(
              SessionCompleteStrings.volume,
              volume == null
                  ? AppStrings.onboardingReviewEmptyValue
                  : SessionCompleteFormat.volume(volume, unit),
            ),
            feel == null
                ? SessionCompleteStat(
                    SessionCompleteStrings.sets,
                    '${summary.loggedSets}',
                  )
                : SessionCompleteStat(
                    WorkoutHistoryStrings.feel,
                    WorkoutHistoryStrings.feelLabel(feel),
                  ),
          ],
        ),
        if (detail.notes?.trim().isNotEmpty ?? false) ...[
          AppWhiteSpace.hMd,
          Container(
            key: const ValueKey('history_detail_notes'),
            padding: const EdgeInsets.all(AppWorkoutHistoryTokens.cardPadding),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLowest,
              border: Border.all(color: context.semanticColors.line),
              borderRadius: BorderRadius.circular(
                AppWorkoutHistoryTokens.cardRadius,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.sessionNotes,
                  style: AppTextStyles.labelSm.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                AppWhiteSpace.hXs,
                Text(
                  detail.notes!,
                  style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CorrectHint extends StatelessWidget {
  const _CorrectHint();

  @override
  Widget build(BuildContext context) => Text(
    WorkoutHistoryStrings.correctHint,
    style: AppTextStyles.bodySm.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    ),
  );
}

/// Share (coming soon, not tappable) and Repeat workout, pinned at the
/// bottom; stacked under large text.
class _DetailActions extends StatelessWidget {
  const _DetailActions({required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final share = Tooltip(
      message: WorkoutHistoryStrings.shareComingSoon,
      child: Semantics(
        label: AppStrings.share,
        hint: WorkoutHistoryStrings.shareComingSoon,
        enabled: false,
        button: true,
        excludeSemantics: true,
        child: Container(
          key: const ValueKey('history_share'),
          constraints: const BoxConstraints(
            minHeight: AppWorkoutHistoryTokens.actionHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: ShapeDecoration(
            color: context.semanticColors.surface2,
            shape: const StadiumBorder(),
          ),
          child: Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  AppStrings.share,
                  style: AppTextStyles.labelMd.copyWith(
                    fontSize: AppFontSizes.body,
                    color: cs.onSurfaceVariant.withValues(
                      alpha: AppWorkoutHistoryTokens.disabledOpacity,
                    ),
                  ),
                ),
                Text(
                  WorkoutHistoryStrings.soon,
                  style: AppTextStyles.labelXs.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final repeat = FilledButton(
      key: const Key('history_repeat_workout'),
      style: AppPillButtons.primary(context).copyWith(
        minimumSize: const WidgetStatePropertyAll(
          Size.fromHeight(AppWorkoutHistoryTokens.actionHeight),
        ),
        textStyle: WidgetStatePropertyAll(
          AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.body),
        ),
      ),
      onPressed: () => context.pushNamed(
        AppRoutes.workoutRunnerRepeat().name,
        pathParameters: {'sessionId': sessionId},
      ),
      child: const Text(
        WorkoutHistoryStrings.repeatWorkout,
        textAlign: TextAlign.center,
      ),
    );
    final stacked = HistoryLayout.largeText(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.heroPadding,
          right: AppSpacing.heroPadding,
          top: AppSpacing.sm,
          bottom: AppSpacing.md,
        ),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [repeat, AppWhiteSpace.hSm, share],
              )
            : Row(
                children: [
                  Expanded(child: share),
                  const SizedBox(width: AppWorkoutHistoryTokens.tileGap),
                  Expanded(child: repeat),
                ],
              ),
      ),
    );
  }
}
