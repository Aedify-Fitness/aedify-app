import 'package:aedify/features/analytics/presentation/widgets/stats_muscles_card.dart';
import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/stats_tab.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_insights_panel.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_plateau_panel.dart';
import 'package:aedify/features/analytics/presentation/widgets/stats_history_widgets.dart';
import 'package:aedify/features/analytics/presentation/widgets/stats_overview_widgets.dart';
import 'package:aedify/features/analytics/presentation/widgets/strength_baseline_panel.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Stats tab (design v2). Overview: one range control drives every section.
/// History: month calendar and completed workouts.
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key, this.initialTab = StatsTab.overview});

  /// The tab shown when the route opens, e.g. from `?tab=history`.
  final StatsTab initialTab;
  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.fourWeeks;
  late StatsTab _tab = widget.initialTab;

  @override
  void didUpdateWidget(AnalyticsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) _tab = widget.initialTab;
  }

  void _selectTab(StatsTab tab) => setState(() => _tab = tab);
  void _refresh() => AnalyticsViewProviders.refresh(ref);
  void _exercise(int id) => context.pushNamed(
    AppRoutes.analyticsExerciseHistory().name,
    pathParameters: {'id': '$id'},
  );

  @override
  Widget build(BuildContext context) {
    final header = StatsHeader(tab: _tab, onTab: _selectTab);
    if (_tab == StatsTab.history) {
      return AnalyticsPage(
        key: const ValueKey(StatsTab.history),
        tabRoot: true,
        onRefresh: () async => _refresh(),
        children: [header, const StatsHistoryTab()],
      );
    }
    final data = ref.watch(
      AnalyticsViewProviders.dataProvider((range: _range, exerciseId: null)),
    );
    final units = ref.watch(AnalyticsViewProviders.unitsProvider);
    final now = ref.watch(PlateauProviders.clockProvider)();
    final children = <Widget>[
      header,
      AnalyticsRangePicker(
        range: _range,
        onChanged: (range) => setState(() => _range = range),
      ),
    ];
    if (data.hasError || units.hasError) {
      children.add(
        AnalyticsMessage(
          message: AppErrorStrings.analyticsLoadFailed,
          error: true,
          action: AppStrings.retry,
          onAction: _refresh,
        ),
      );
    } else if (data.isLoading || units.isLoading) {
      children.add(const AnalyticsLoading());
    } else {
      final view = data.requireValue;
      final unit = units.requireValue;
      if (view.workingSets == 0) {
        children.add(
          AnalyticsMessage(
            title: view.hasAnyHistory
                ? AnalyticsStrings.emptyRange
                : AnalyticsStrings.emptyTitle,
            message: view.hasAnyHistory
                ? AnalyticsStrings.emptyRangeHint
                : AnalyticsStrings.emptyHint,
            action: AppStrings.logWorkout,
            onAction: () => context.pushNamed(AppRoutes.logWorkout().name),
          ),
        );
      } else {
        children.addAll([
          StatsKpiRow(data: view, unit: unit, range: _range),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StatsWeeklyVolumeCard(data: view, unit: unit, range: _range),
              AnalyticsPlateauPanel(
                names: view.exerciseNames,
                onExercise: _exercise,
                leadingGap: AppStatsTokens.sectionGap,
              ),
            ],
          ),
          if (view.muscleSets.isNotEmpty)
            StatsMusclesCard(data: view, range: _range),
          StatsRecordsStrip(
            records: view.recentRecords,
            recordSets: view.recordSets,
            names: view.exerciseNames,
            unit: unit,
            now: now,
            onExercise: _exercise,
          ),
          StatsExerciseList(
            exercises: view.exercises,
            unit: unit,
            onExercise: _exercise,
          ),
        ]);
      }
      children.addAll([
        StrengthBaselinePanel(
          unit: unit,
          onExercise: _exercise,
          currentMaxKg: view.bestEstimatedMaxKg,
        ),
        AnalyticsInsightsPanel(
          range: _range,
          unit: unit,
          beforeExport: _RecentWorkouts(
            unit: unit,
            onSeeAll: () => _selectTab(StatsTab.history),
          ),
        ),
      ]);
    }
    return AnalyticsPage(
      key: const ValueKey(StatsTab.overview),
      tabRoot: true,
      onRefresh: () async => _refresh(),
      children: children,
    );
  }
}

class _RecentWorkouts extends ConsumerWidget {
  const _RecentWorkouts({required this.unit, required this.onSeeAll});
  final PreferredUnit unit;
  final VoidCallback onSeeAll;

  static const _count = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Totals and PR flags come from every logged set, whatever the range.
    final summaries =
        ref
            .watch(
              AnalyticsViewProviders.dataProvider((
                range: AnalyticsRange.allTime,
                exerciseId: null,
              )),
            )
            .asData
            ?.value
            .sessionSummaries ??
        const <String, AnalyticsSessionSummary>{};
    return ref
        .watch(AnalyticsViewProviders.recentWorkoutsProvider)
        .when(
          loading: () => const AnalyticsLoading(),
          error: (_, _) => AnalyticsMessage(
            message: AppStrings.workoutHistoryLoadFailed,
            error: true,
            action: AppStrings.retry,
            onAction: () =>
                ref.invalidate(AnalyticsViewProviders.recentWorkoutsProvider),
          ),
          data: (workouts) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnalyticsSectionTitle(
                AnalyticsStrings.recentWorkouts,
                trailing: AnalyticsLink(
                  key: const ValueKey('stats_recent_workouts_all'),
                  label: StatsStrings.seeAll,
                  onPressed: onSeeAll,
                ),
              ),
              AppWhiteSpace.hSm,
              if (workouts.isEmpty)
                AnalyticsCaption(AppStrings.noWorkoutHistoryYet),
              for (final (index, workout) in workouts.take(_count).indexed) ...[
                if (index > 0) const SizedBox(height: AppStatsTokens.rowGap),
                StatsWorkoutRow(
                  key: ValueKey('stats_workout_${workout.sessionId}'),
                  item: workout,
                  summary: summaries[workout.sessionId],
                  unit: unit,
                  onTap: () => context.pushNamed(
                    AppRoutes.workoutHistoryDetail().name,
                    pathParameters: {'sessionId': workout.sessionId},
                  ),
                ),
              ],
            ],
          ),
        );
  }
}
