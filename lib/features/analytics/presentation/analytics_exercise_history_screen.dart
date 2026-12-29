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
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/formatters/distance_formatter.dart';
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
    final detail = ref
        .watch(AppProviders.exerciseDetailControllerProvider(id))
        .asData
        ?.value;
    final detailName = detail?.name;
    final kind = _HistoryKind.of(detail);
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
        if (kind == _HistoryKind.distance)
          ExerciseHistoryChart(
            primary: overview.totalDistanceTrend,
            secondary: overview.longestSetTrend,
            metric: ExerciseHistoryChartMetric.distance(unit),
          )
        else if (kind.isHold)
          ExerciseHistoryChart(
            primary: overview.longestHoldTrend,
            secondary: overview.holdTimeTrend,
            metric: ExerciseHistoryChartMetric.hold(),
          )
        else
          ExerciseHistoryChart(
            primary: overview.estimatedMaxTrend,
            secondary: overview.topSetTrend,
            metric: ExerciseHistoryChartMetric.strength(unit),
            reference: showProfile
                ? (date: baseline.recordedAt, value: baseline.weightKg)
                : null,
            referenceLabel: ExerciseHistoryStrings.profileMax,
          ),
        _BestsGrid(overview: overview, unit: unit, kind: kind),
        // Plateau checks read weight × reps sets only.
        if (kind == _HistoryKind.strength)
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
                _SessionRow(session: session, unit: unit, kind: kind),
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

  /// One set's label. [compact] holds read "20×0:45"; elsewhere a loaded
  /// timed set reads "20 × 0:45".
  static String set(
    ExerciseHistorySetSummary set,
    PreferredUnit unit, {
    bool compact = false,
  }) {
    final reps = set.reps ?? 0;
    final weight = set.weightKg ?? 0;
    if (weight > 0 && reps > 0) {
      return ExerciseHistoryStrings.compactSet(number(weight, unit), reps);
    }
    if (reps > 0) return ExerciseHistoryStrings.repsOnly(reps);
    final seconds = set.durationSeconds ?? 0;
    if (seconds > 0 && !set.hasDistance) {
      final time = clock(seconds);
      if (weight <= 0) {
        return compact ? time : ExerciseHistoryStrings.seconds(seconds);
      }
      return compact
          ? ExerciseHistoryStrings.compactHold(number(weight, unit), time)
          : ExerciseHistoryStrings.weightedHold(number(weight, unit), time);
    }
    if (set.hasDistance) {
      final distance = DistanceFormatter.label(set.distanceMeters!, unit);
      return seconds > 0
          ? ExerciseHistoryStrings.distanceSet(distance, clock(seconds))
          : distance;
    }
    return ExerciseHistoryStrings.seconds(seconds);
  }

  static String clock(int seconds) => AnalyticsFormat.clock(seconds);
}

class _BestsGrid extends StatelessWidget {
  const _BestsGrid({
    required this.overview,
    required this.unit,
    required this.kind,
  });

  final ExerciseHistoryOverview overview;
  final PreferredUnit unit;
  final _HistoryKind kind;

  @override
  Widget build(BuildContext context) {
    final tiles = switch (kind) {
      _HistoryKind.distance => _distanceTiles(),
      _HistoryKind.hold || _HistoryKind.weightedHold => _holdTiles(),
      _HistoryKind.strength => _strengthTiles(),
    };
    Widget tile(int i) {
      final (label, value, caption) = tiles[i];
      return _BestTile(
        key: ValueKey('exercise_history_best_$i'),
        label: label,
        value: value,
        date: caption,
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

  /// (label, value, caption) for one best performance.
  static (String, String, String) _best(
    String label,
    ExerciseHistoryBest? best,
    String Function(ExerciseHistoryBest) format, {
    String empty = StatsStrings.notLogged,
  }) => (
    label,
    best == null ? AppStrings.onboardingReviewEmptyValue : format(best),
    best == null ? empty : AnalyticsFormat.dayMonth(best.date),
  );

  List<(String, String, String)> _distanceTiles() {
    String distance(ExerciseHistoryBest b) =>
        DistanceFormatter.label(b.distanceMeters!, unit);
    final total = overview.totalDistanceMeters;
    return [
      _best(ExerciseHistoryStrings.longestSet, overview.longestSet, distance),
      _best(
        ExerciseHistoryStrings.longestSession,
        overview.longestSession,
        distance,
      ),
      _best(
        ExerciseHistoryStrings.bestPace,
        overview.bestPace,
        (b) =>
            DistanceFormatter.paceFromSecondsPerMetre(b.secondsPerMetre!, unit),
        empty: ExerciseHistoryStrings.paceNeedsTime,
      ),
      (
        ExerciseHistoryStrings.totalDistance,
        total == null
            ? AppStrings.onboardingReviewEmptyValue
            : DistanceFormatter.label(total, unit),
        total == null
            ? StatsStrings.notLogged
            : ExerciseHistoryStrings.sessionCount(
                overview.sessions
                    .where((s) => s.totalDistanceMeters != null)
                    .length,
              ),
      ),
    ];
  }

  List<(String, String, String)> _holdTiles() {
    String clock(ExerciseHistoryBest b) => _Weights.clock(b.seconds!);
    String hold(ExerciseHistoryBest b) => b.weightKg == null
        ? clock(b)
        : ExerciseHistoryStrings.weightedHold(
            _Weights.weight(b.weightKg!, unit),
            clock(b),
          );
    final total = overview.totalHoldSeconds;
    return [
      _best(ExerciseHistoryStrings.longestHold, overview.longestHold, hold),
      _best(
        ExerciseHistoryStrings.longestSession,
        overview.mostHoldTime,
        clock,
      ),
      if (kind == _HistoryKind.weightedHold)
        _best(ExerciseHistoryStrings.heaviestHold, overview.heaviestHold, hold)
      else
        _best(
          ExerciseHistoryStrings.mostHolds,
          overview.mostHolds,
          (b) => ExerciseHistoryStrings.holdCount(b.count!),
        ),
      (
        ExerciseHistoryStrings.totalTime,
        total == null
            ? AppStrings.onboardingReviewEmptyValue
            : _Weights.clock(total),
        total == null
            ? StatsStrings.notLogged
            : ExerciseHistoryStrings.sessionCount(
                overview.sessions
                    .where((s) => s.totalHoldSeconds != null)
                    .length,
              ),
      ),
    ];
  }

  List<(String, String, String)> _strengthTiles() {
    String setValue(ExerciseHistoryBest best) => best.weightKg == null
        ? ExerciseHistoryStrings.repsOnly(best.reps!)
        : ExerciseHistoryStrings.weightTimesReps(
            _Weights.weight(best.weightKg!, unit),
            best.reps!,
          );
    return [
      _best(
        ExerciseHistoryStrings.bestEstimatedMax,
        overview.bestEstimatedMax,
        (b) => _Weights.weight(b.valueKg!, unit),
      ),
      _best(ExerciseHistoryStrings.heaviestSet, overview.heaviestSet, setValue),
      _best(ExerciseHistoryStrings.mostReps, overview.mostReps, setValue),
      _best(
        ExerciseHistoryStrings.bestVolume,
        overview.bestVolume,
        (b) => _Weights.volume(b.valueKg!, unit),
      ),
    ];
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
  const _SessionRow({
    required this.session,
    required this.unit,
    required this.kind,
  });

  final ExerciseHistorySessionSummary session;
  final PreferredUnit unit;

  /// Distance rows show the session's distance and hold rows its longest
  /// hold, where strength rows show e1RM.
  final _HistoryKind kind;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final date =
        '${DateFormat.E().format(session.completedAt.toLocal())} ${AnalyticsFormat.dayMonth(session.completedAt)}';
    final sets = session.sets
        .map((s) => _Weights.set(s, unit, compact: kind.isHold))
        .join(ExerciseHistoryStrings.setSeparator);
    final total = session.totalDistanceMeters;
    final longest = session.longestHoldSeconds;
    final e1rm = kind == _HistoryKind.distance
        ? (total == null ? '' : DistanceFormatter.label(total, unit))
        : kind.isHold
        ? (longest == null ? '' : _Weights.clock(longest))
        : session.bestEstimatedMaxKg == null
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

/// Which layout the page uses, from the exercise's logging type.
enum _HistoryKind {
  strength,
  distance,

  /// A strength exercise logged by time: dead hangs, planks.
  hold,

  /// A strength exercise logged by weight and time.
  weightedHold;

  bool get isHold => this == hold || this == weightedHold;

  static _HistoryKind of(ExerciseDetailViewData? detail) =>
      switch (detail?.loggingType) {
        ExerciseLoggingType.distance => distance,
        ExerciseLoggingType.duration
            when detail!.modality == ExerciseModality.strength =>
          hold,
        ExerciseLoggingType.durationWeight
            when detail!.modality == ExerciseModality.strength =>
          weightedHold,
        _ => strength,
      };
}
