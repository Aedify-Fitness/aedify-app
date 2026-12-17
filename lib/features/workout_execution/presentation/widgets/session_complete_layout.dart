import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/domain/personal_record.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/workout_execution/domain/session_complete_summary.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/presentation/session_complete_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Scrollable session-complete page: content on top, Done/Share pinned below.
class SessionCompleteScaffold extends StatelessWidget {
  const SessionCompleteScaffold({
    super.key,
    required this.children,
    required this.onDone,
    this.onShare,
  });

  final List<Widget> children;
  final VoidCallback onDone;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      bottom: false,
      child: ListView.separated(
        padding: const EdgeInsets.only(
          left: AppSpacing.heroPadding,
          right: AppSpacing.heroPadding,
          top: AppSessionCompleteTokens.topPadding - AppSpacing.lg,
          bottom: AppSpacing.lg,
        ),
        itemCount: children.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppSessionCompleteTokens.sectionGap),
        itemBuilder: (_, index) => children[index],
      ),
    ),
    bottomNavigationBar: _SessionCompleteActions(
      onDone: onDone,
      onShare: onShare,
    ),
  );
}

/// Check badge, overline, "saved" chip and headline.
class SessionCompleteHero extends StatelessWidget {
  const SessionCompleteHero({
    super.key,
    required this.headline,
    this.supporting,
    this.overline = SessionCompleteStrings.overline,
  });

  final String headline;
  final String? supporting;
  final String overline;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Column(
      key: const ValueKey<String>('session_complete_hero'),
      children: [
        Container(
          width: AppSessionCompleteTokens.checkCircleSize,
          height: AppSessionCompleteTokens.checkCircleSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primary,
            shape: BoxShape.circle,
          ),
          child: SvgPicture.asset(
            OutlinedSvgAssets.check,
            width: AppSessionCompleteTokens.checkIconSize,
            height: AppSessionCompleteTokens.checkIconSize,
            colorFilter: ColorFilter.mode(colors.onPrimary, BlendMode.srcIn),
          ),
        ),
        const SizedBox(height: AppSessionCompleteTokens.heroGap),
        Text(
          overline.toUpperCase(),
          textAlign: TextAlign.center,
          style: AppTextStyles.overline.copyWith(
            color: context.semanticColors.blueText,
            letterSpacing: AppSessionCompleteTokens.overlineLetterSpacing,
          ),
        ),
        const SizedBox(height: AppSessionCompleteTokens.heroGap),
        const _SavedChip(),
        const SizedBox(height: AppSessionCompleteTokens.heroGap),
        Semantics(
          header: true,
          child: Text(
            headline,
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineLg.copyWith(color: colors.onSurface),
          ),
        ),
        if (supporting != null) ...[
          AppWhiteSpace.hSm,
          Text(
            supporting!,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _SavedChip extends StatelessWidget {
  const _SavedChip();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(
      minHeight: AppSessionCompleteTokens.chipHeight,
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.controlGap,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: context.colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.full),
      border: Border.all(
        color: context.semanticColors.line,
        width: AppSizing.divider,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          OutlinedSvgAssets.check,
          width: AppSessionCompleteTokens.chipIconSize,
          height: AppSessionCompleteTokens.chipIconSize,
          colorFilter: ColorFilter.mode(
            context.semanticColors.blueText,
            BlendMode.srcIn,
          ),
        ),
        AppWhiteSpace.wSnug,
        Flexible(
          child: Text(
            SessionCompleteStrings.savedToHistory,
            style: AppTextStyles.labelSm.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

/// One label/value pair in the stat row.
class SessionCompleteStat {
  const SessionCompleteStat(this.label, this.value);

  final String label;
  final String value;
}

/// Three equal stat tiles; stacks vertically under large text.
class SessionCompleteStatTiles extends StatelessWidget {
  const SessionCompleteStatTiles({super.key, required this.stats});

  final List<SessionCompleteStat> stats;

  /// Duration, volume and a count tile, formatted for [unit].
  static List<SessionCompleteStat> standard(
    SessionCompleteSummary summary,
    PreferredUnit unit, {
    required SessionCompleteStat count,
  }) => [
    SessionCompleteStat(
      SessionCompleteStrings.duration,
      SessionCompleteFormat.duration(summary.durationSeconds),
    ),
    SessionCompleteStat(
      SessionCompleteStrings.volume,
      SessionCompleteFormat.volume(summary.volumeKg, unit),
    ),
    count,
  ];

  @override
  Widget build(BuildContext context) {
    final largeText =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
        AppFontSizes.sm * AppWorkoutRunnerTokens.largeTextBreakpoint;
    final tiles = [
      for (final stat in stats) _StatTile(stat: stat, fill: !largeText),
    ];
    if (largeText) {
      return Column(
        key: const ValueKey<String>('session_complete_stats'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final entry in tiles.indexed) ...[
            if (entry.$1 > 0) AppWhiteSpace.hCompact,
            entry.$2,
          ],
        ],
      );
    }
    return IntrinsicHeight(
      key: const ValueKey<String>('session_complete_stats'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final entry in tiles.indexed) ...[
            if (entry.$1 > 0) AppWhiteSpace.wCompact,
            Expanded(child: entry.$2),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.stat, required this.fill});

  final SessionCompleteStat stat;
  final bool fill;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${stat.label}: ${stat.value}',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSessionCompleteTokens.tilePaddingHorizontal,
        vertical: AppSessionCompleteTokens.tilePaddingVertical,
      ),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(
          AppSessionCompleteTokens.tileRadius,
        ),
        border: Border.all(
          color: context.semanticColors.line,
          width: AppSizing.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            stat.label,
            style: AppTextStyles.labelXs.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          AppWhiteSpace.hXs,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              stat.value,
              maxLines: 1,
              style: AppTextStyles.headlineXs.copyWith(
                color: context.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A record achieved in this session, ready to display.
class SessionRecordEntry {
  const SessionRecordEntry({
    required this.exerciseName,
    required this.kind,
    required this.value,
    this.delta,
  });

  final String exerciseName;
  final String kind;
  final String value;
  final String? delta;

  /// Non-baseline records from [history] set in [sessionId], newest first.
  static List<SessionRecordEntry> fromHistory({
    required Iterable<PersonalRecord> history,
    required String sessionId,
    required List<WorkoutRunnerExerciseItem> exercises,
    required PreferredUnit unit,
  }) {
    final names = {
      for (final exercise in exercises)
        exercise.exerciseId: exercise.exerciseName,
    };
    return [
      for (final record in history)
        if (record.sessionId == sessionId && !record.isBaseline)
          SessionRecordEntry(
            exerciseName: names[record.exerciseId] ?? '',
            kind: AnalyticsFormat.recordTitle(record, unit),
            value: AnalyticsFormat.recordValue(record, unit),
            delta: SessionCompleteFormat.recordDelta(record, unit),
          ),
    ].reversed.toList();
  }
}

/// Ember "Personal records" block; renders nothing when [records] is empty.
class SessionRecordsCard extends StatelessWidget {
  const SessionRecordsCard({super.key, required this.records});

  final List<SessionRecordEntry> records;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) return const SizedBox.shrink();
    final ember = context.semanticColors.ember;
    final colors = context.colorScheme;
    return Container(
      key: const ValueKey<String>('session_complete_records'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSessionCompleteTokens.cardPadding,
        vertical: AppSessionCompleteTokens.cardPadding,
      ),
      decoration: BoxDecoration(
        color: context.semanticColors.emberSoft,
        borderRadius: BorderRadius.circular(
          AppSessionCompleteTokens.cardRadius,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                OutlinedSvgAssets.trophy,
                width: AppSizing.iconSm,
                height: AppSizing.iconSm,
                colorFilter: ColorFilter.mode(ember, BlendMode.srcIn),
              ),
              AppWhiteSpace.wSm,
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    SessionCompleteStrings.personalRecords,
                    style: AppTextStyles.labelMd.copyWith(color: ember),
                  ),
                ),
              ),
            ],
          ),
          for (final record in records) ...[
            AppWhiteSpace.hControlGap,
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.roomy,
                vertical: AppSpacing.controlGap,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(
                  AppSessionCompleteTokens.recordRowRadius,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.exerciseName,
                          style: AppTextStyles.labelMd.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        AppWhiteSpace.hXxs,
                        Text(
                          record.kind,
                          style: AppTextStyles.labelSm.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppWhiteSpace.wControlGap,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        record.value,
                        style: AppTextStyles.titleLg.copyWith(
                          color: colors.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (record.delta != null) ...[
                        AppWhiteSpace.hXxs,
                        Text(
                          record.delta!,
                          style: AppTextStyles.labelSm.copyWith(
                            color: ember,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Status of one exercise in the end-of-session summary.
enum SessionExerciseStatus { complete, partial, skipped }

/// Per-exercise rows; rows with completed logs open history for correction.
class SessionExerciseSummary extends StatelessWidget {
  const SessionExerciseSummary({
    super.key,
    required this.exercises,
    required this.unit,
    required this.onOpenHistory,
  });

  final List<WorkoutRunnerExerciseItem> exercises;
  final PreferredUnit unit;
  final VoidCallback onOpenHistory;

  static SessionExerciseStatus statusOf(WorkoutRunnerExerciseItem exercise) =>
      exercise.isCompleted
      ? SessionExerciseStatus.complete
      : exercise.sets.any((set) => set.completed)
      ? SessionExerciseStatus.partial
      : SessionExerciseStatus.skipped;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            SessionCompleteStrings.exerciseSummary,
            style: AppTextStyles.titleMd.copyWith(
              fontFamily: AppTextStyles.interTight,
              color: colors.onSurface,
            ),
          ),
        ),
        for (final exercise in exercises) ...[
          AppWhiteSpace.hSm,
          _ExerciseRow(
            exercise: exercise,
            status: statusOf(exercise),
            unit: unit,
            onTap: exercise.canCorrectLogs ? onOpenHistory : null,
          ),
        ],
      ],
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.exercise,
    required this.status,
    required this.unit,
    required this.onTap,
  });

  final WorkoutRunnerExerciseItem exercise;
  final SessionExerciseStatus status;
  final PreferredUnit unit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final completedSets = exercise.sets.where((set) => set.completed).length;
    final subtitle = status == SessionExerciseStatus.skipped
        ? SessionCompleteStrings.plannedSets(exercise.sets.length)
        : SessionCompleteStrings.setsAndVolume(
            completedSets,
            SessionCompleteFormat.volume(
              SessionCompleteSummary.exerciseVolumeKg(exercise),
              unit,
            ),
          );
    final badge = switch (status) {
      SessionExerciseStatus.complete => null,
      SessionExerciseStatus.partial => SessionCompleteStrings.partial,
      SessionExerciseStatus.skipped => SessionCompleteStrings.skipped,
    };
    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          AppSessionCompleteTokens.tileRadius,
        ),
        side: BorderSide(
          color: context.semanticColors.line,
          width: AppSizing.divider,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('completion_exercise_${exercise.id}'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.roomy,
              vertical: AppSpacing.controlGap,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.exerciseName,
                        style: AppTextStyles.labelMd.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      Text(
                        subtitle,
                        style: AppTextStyles.labelSm.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null) ...[
                  AppWhiteSpace.wSm,
                  Text(
                    badge,
                    style: AppTextStyles.labelSm.copyWith(
                      color: status == SessionExerciseStatus.partial
                          ? context.semanticColors.ember
                          : colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (onTap != null) ...[
                  AppWhiteSpace.wSm,
                  SvgPicture.asset(
                    OutlinedSvgAssets.chevronRight,
                    width: AppSizing.iconSm,
                    height: AppSizing.iconSm,
                    colorFilter: ColorFilter.mode(
                      colors.onSurfaceVariant,
                      BlendMode.srcIn,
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
}

class _SessionCompleteActions extends StatelessWidget {
  const _SessionCompleteActions({required this.onDone, required this.onShare});

  final VoidCallback onDone;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.heroPadding,
            right: AppSpacing.heroPadding,
            top: AppSpacing.sm,
            bottom: AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const ValueKey<String>('session_complete_done'),
                onPressed: onDone,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  minimumSize: const Size.fromHeight(
                    AppSessionCompleteTokens.doneHeight,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: AppTextStyles.labelMd.copyWith(
                    fontSize: AppFontSizes.md,
                  ),
                ),
                child: const Text(SessionCompleteStrings.done),
              ),
              if (onShare != null) ...[
                AppWhiteSpace.hCompact,
                TextButton(
                  key: const ValueKey<String>('session_complete_share'),
                  onPressed: onShare,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onSurface,
                    minimumSize: const Size.fromHeight(
                      AppSessionCompleteTokens.shareHeight,
                    ),
                    shape: const StadiumBorder(),
                    textStyle: AppTextStyles.labelMd,
                  ),
                  child: const Text(SessionCompleteStrings.shareSummary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Display formatting for the session-complete screens.
abstract final class SessionCompleteFormat {
  /// "52:40" or "1:05:12".
  static String duration(int totalSeconds) {
    final seconds = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = seconds ~/ Duration.secondsPerHour;
    final minutes =
        (seconds % Duration.secondsPerHour) ~/ Duration.secondsPerMinute;
    final rest = seconds % Duration.secondsPerMinute;
    final mm = minutes.toString().padLeft(hours > 0 ? 2 : 1, '0');
    final ss = rest.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
  }

  /// Compact volume in the preferred unit, e.g. "6.8K kg".
  static String volume(double volumeKg, PreferredUnit unit) =>
      '${AnalyticsFormat.compact(unit.toDisplayWeight(volumeKg))} '
      '${unit.weightUnit}';

  /// "+3.5 kg" / "+2 reps" against the previous best, when known.
  static String? recordDelta(PersonalRecord record, PreferredUnit unit) {
    final previous = record.previousValue;
    if (previous == null) return null;
    final diff = record.value - previous;
    if (diff <= 0) return null;
    return switch (record.type) {
      PersonalRecordType.maxReps ||
      PersonalRecordType.maxRepsAtWeight => SessionCompleteStrings.improvement(
        '$diff ${AnalyticsStrings.repsUnit}',
      ),
      PersonalRecordType.volume ||
      PersonalRecordType.maxWeight ||
      PersonalRecordType.estimatedOneRepMax =>
        SessionCompleteStrings.improvement(
          '${AnalyticsFormat.number(unit.toDisplayWeight(diff.toDouble()))} '
          '${unit.weightUnit}',
        ),
    };
  }
}
