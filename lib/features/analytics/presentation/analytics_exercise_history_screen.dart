import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/application/strength_baseline_providers.dart';
import 'package:aedify/features/analytics/domain/exercise_history_overview.dart';
import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/exercise_history_strings.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_plateau_panel.dart';
import 'package:aedify/features/analytics/presentation/widgets/exercise_history_chart.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// One exercise's history: e1RM and top-set trend, bests and sessions
/// (ExerciseHistory design). Built from completed working sets on device.
class AnalyticsExerciseHistoryScreen extends ConsumerStatefulWidget {
  const AnalyticsExerciseHistoryScreen({super.key, required this.exerciseId});
  final int? exerciseId;
  @override
  ConsumerState<AnalyticsExerciseHistoryScreen> createState() =>
      _AnalyticsExerciseHistoryScreenState();
}

class _AnalyticsExerciseHistoryScreenState
    extends ConsumerState<AnalyticsExerciseHistoryScreen> {
  ExerciseHistoryRange _range = ExerciseHistoryRange.threeMonths;

  void _refresh() {
    final id = widget.exerciseId;
    AnalyticsViewProviders.refresh(ref, exerciseId: id);
    if (id != null) {
      ref.invalidate(AppProviders.exerciseDetailControllerProvider(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.exerciseId;
    if (id == null) {
      return AnalyticsPage(
        onRefresh: () async {},
        children: const [
          AppPageHeader(title: AppStrings.analytics),
          AnalyticsMessage(message: AppErrorStrings.notFoundMessage),
        ],
      );
    }
    final history = ref.watch(AnalyticsViewProviders.historyProvider(id));
    final units = ref.watch(AnalyticsViewProviders.unitsProvider);
    final baseline = ref
        .watch(StrengthBaselineProviders.baselines)
        .asData
        ?.value
        .where((b) => b.exerciseId == id)
        .firstOrNull;
    final detailName = ref
        .watch(AppProviders.exerciseDetailControllerProvider(id))
        .asData
        ?.value
        ?.name;
    final sessions = history.asData?.value;
    final name =
        detailName ??
        baseline?.exerciseName ??
        sessions
            ?.expand((s) => s.exercises)
            .where((e) => e.exerciseId == id)
            .firstOrNull
            ?.exerciseName ??
        WorkoutHistoryStrings.exerciseReference(id);
    final now = ref.watch(PlateauProviders.clockProvider)();

    final children = <Widget>[
      AppPageHeader(title: ExerciseHistoryStrings.title(name)),
      AppSegmentedTabs(
        keyPrefix: 'exercise_history_range',
        height: AppSegmentedTabsTokens.compactHeight,
        labels: [
          for (final r in ExerciseHistoryRange.values)
            ExerciseHistoryStrings.range(r),
        ],
        selectedIndex: _range.index,
        onSelected: (i) =>
            setState(() => _range = ExerciseHistoryRange.values[i]),
      ),
    ];
    if (history.hasError || units.hasError) {
      children.add(
        AnalyticsMessage(
          message: AppErrorStrings.analyticsLoadFailed,
          error: true,
          action: AppStrings.retry,
          onAction: _refresh,
        ),
      );
    } else if (sessions == null || units.isLoading) {
      children.add(const AnalyticsLoading());
    } else {
      final unit = units.requireValue;
      final overview = ExerciseHistoryOverview.from(
        sessions,
        range: _range,
        now: now,
      );
      final from = _range.start(now);
      final showProfile =
          baseline != null &&
          !baseline.recordedAt.isAfter(now) &&
          (from == null || !baseline.recordedAt.isBefore(from));
      children.addAll([
        ExerciseHistoryChart(
          estimatedMax: overview.estimatedMaxTrend,
          topSet: overview.topSetTrend,
          profileMax: showProfile
              ? (date: baseline.recordedAt, kg: baseline.weightKg)
              : null,
          unit: unit,
        ),
        _BestsGrid(overview: overview, unit: unit),
        AnalyticsPlateauPanel(exerciseId: id, names: {id: name}),
        Semantics(
          header: true,
          child: Text(
            AnalyticsStrings.sessions,
            style: AppTextStyles.headlineSm.copyWith(
              fontSize: AppFontSizes.headline,
              fontWeight: FontWeight.w600,
              color: context.colorScheme.onSurface,
            ),
          ),
        ),
        if (overview.sessions.isEmpty)
          AnalyticsMessage(message: ExerciseHistoryStrings.empty)
        else
          Column(
            key: const Key('exercise_history_sessions'),
            children: [
              for (final (index, session) in overview.sessions.indexed) ...[
                if (index > 0)
                  const SizedBox(height: AppExerciseHistoryTokens.gap),
                _SessionRow(session: session, unit: unit),
              ],
            ],
          ),
        AnalyticsCaption(ExerciseHistoryStrings.workingSetsOnly),
      ]);
    }
    return AnalyticsPage(onRefresh: () async => _refresh(), children: children);
  }
}

/// Display helpers for weights on this page ("82.5 kg", "2,540 kg").
abstract final class _Weights {
  static String number(double kg, PreferredUnit unit) {
    final value = unit.toDisplayWeight(kg);
    return NumberFormat.decimalPatternDigits(
      decimalDigits: value == value.roundToDouble() ? 0 : 1,
    ).format(value);
  }

  static String weight(double kg, PreferredUnit unit) =>
      '${number(kg, unit)} ${unit.weightUnit}';

  static String volume(double kg, PreferredUnit unit) =>
      '${NumberFormat.decimalPattern().format(unit.toDisplayWeight(kg).round())} ${unit.weightUnit}';

  static String set(ExerciseHistorySetSummary set, PreferredUnit unit) {
    final reps = set.reps ?? 0;
    final weight = set.weightKg ?? 0;
    if (weight > 0 && reps > 0) {
      return ExerciseHistoryStrings.compactSet(number(weight, unit), reps);
    }
    if (reps > 0) return ExerciseHistoryStrings.repsOnly(reps);
    if ((set.durationSeconds ?? 0) > 0) {
      return ExerciseHistoryStrings.seconds(set.durationSeconds!);
    }
    final meters = set.distanceMeters ?? 0;
    return ExerciseHistoryStrings.meters(
      NumberFormat.decimalPatternDigits(decimalDigits: 0).format(meters),
    );
  }
}

class _BestsGrid extends StatelessWidget {
  const _BestsGrid({required this.overview, required this.unit});

  final ExerciseHistoryOverview overview;
  final PreferredUnit unit;

  @override
  Widget build(BuildContext context) {
    String setValue(ExerciseHistoryBest best) => best.weightKg == null
        ? ExerciseHistoryStrings.repsOnly(best.reps!)
        : ExerciseHistoryStrings.weightTimesReps(
            _Weights.weight(best.weightKg!, unit),
            best.reps!,
          );
    final tiles = [
      (
        ExerciseHistoryStrings.bestEstimatedMax,
        overview.bestEstimatedMax,
        (ExerciseHistoryBest b) => _Weights.weight(b.valueKg!, unit),
      ),
      (ExerciseHistoryStrings.heaviestSet, overview.heaviestSet, setValue),
      (ExerciseHistoryStrings.mostReps, overview.mostReps, setValue),
      (
        ExerciseHistoryStrings.bestVolume,
        overview.bestVolume,
        (ExerciseHistoryBest b) => _Weights.volume(b.valueKg!, unit),
      ),
    ];
    Widget tile(int i) {
      final (label, best, format) = tiles[i];
      return _BestTile(
        key: ValueKey('exercise_history_best_$i'),
        label: label,
        value: best == null
            ? AppStrings.onboardingReviewEmptyValue
            : format(best),
        date: best == null
            ? StatsStrings.notLogged
            : AnalyticsFormat.dayMonth(best.date),
      );
    }

    final stacked =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
        AppFontSizes.sm * AppSegmentedTabsTokens.largeTextScale;
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(height: AppExerciseHistoryTokens.gap),
            tile(i),
          ],
        ],
      );
    }
    return Column(
      children: [
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: AppExerciseHistoryTokens.gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(row * 2)),
                const SizedBox(width: AppExerciseHistoryTokens.gap),
                Expanded(child: tile(row * 2 + 1)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BestTile extends StatelessWidget {
  const _BestTile({
    super.key,
    required this.label,
    required this.value,
    required this.date,
  });

  final String label;
  final String value;
  final String date;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final small = AppTextStyles.bodySm.copyWith(
      fontSize: AppFontSizes.xs,
      color: cs.onSurfaceVariant,
    );
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppExerciseHistoryTokens.tilePadding),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          border: Border.all(color: context.semanticColors.line),
          borderRadius: BorderRadius.circular(
            AppExerciseHistoryTokens.tileRadius,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: small),
            AppWhiteSpace.hXs,
            Text(
              value,
              style: AppTextStyles.headlineSm.copyWith(
                fontSize: AppFontSizes.xl,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            AppWhiteSpace.hXs,
            Text(date, style: small),
          ],
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, required this.unit});

  final ExerciseHistorySessionSummary session;
  final PreferredUnit unit;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final date =
        '${DateFormat.E().format(session.completedAt.toLocal())} ${AnalyticsFormat.dayMonth(session.completedAt)}';
    final sets = session.sets
        .map((s) => _Weights.set(s, unit))
        .join(ExerciseHistoryStrings.setSeparator);
    final e1rm = session.bestEstimatedMaxKg == null
        ? ''
        : _Weights.weight(session.bestEstimatedMaxKg!, unit);
    return Semantics(
      button: true,
      label: ExerciseHistoryStrings.sessionLabel(date, sets, e1rm),
      excludeSemantics: true,
      child: Material(
        color: cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: context.semanticColors.line),
          borderRadius: BorderRadius.circular(
            AppExerciseHistoryTokens.rowRadius,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('exercise_history_session_${session.sessionId}'),
          onTap: () => context.pushNamed(
            AppRoutes.workoutHistoryDetail().name,
            pathParameters: {'sessionId': session.sessionId},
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
                        date,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.body,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        sets,
                        style: AppTextStyles.bodySm.copyWith(
                          fontSize: AppFontSizes.label,
                          color: cs.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (e1rm.isNotEmpty) ...[
                  AppWhiteSpace.wControlGap,
                  Text(
                    e1rm,
                    style: AppTextStyles.labelMd.copyWith(
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
