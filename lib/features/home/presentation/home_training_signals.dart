import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/home/application/home_overview.dart';
import 'package:aedify/features/home/application/home_rest_day_plan.dart';
import 'package:aedify/features/home/home_strings.dart';
import 'package:aedify/features/home/presentation/widgets/home_card.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/plateau_detection/domain/plateau_evaluation.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Streak and weekly-volume tiles, backed by history and the Stats providers.
class HomeStatTiles extends StatelessWidget {
  const HomeStatTiles({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeTilePair(
      first: HomeStreakTile(),
      second: HomeVolumeTile(),
    );
  }
}

class HomeStreakTile extends ConsumerWidget {
  const HomeStreakTile({super.key});

  /// Planned rest days: the active programme's, else the profile's days.
  static HomeRestDayPlan _restDays(WidgetRef ref) {
    final trainingDays =
        ref
            .watch(AppProviders.profileControllerProvider)
            .asData
            ?.value
            .profile
            ?.trainingDays ??
        const <TrainingDay>[];
    final programmes =
        ref
            .watch(AppProviders.programmeLibraryControllerProvider)
            .asData
            ?.value
            .items ??
        const <ProgrammeListItem>[];
    final active = programmes.where((programme) => programme.active);
    final sync = active.isEmpty
        ? null
        : ref
              .watch(AppProviders.programmeSyncProvider(active.first.id))
              .asData
              ?.value;
    if (sync == null) return HomeRestDayPlan.weekdays(trainingDays);
    return HomeRestDayPlan.programme(
      aggregate: sync.aggregate,
      resolution: sync.resolution,
      trainingDays: trainingDays,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(AppProviders.workoutHistoryControllerProvider);
    final items = history.asData?.value.items ?? const [];
    final summary = HomeStreakSummary.fromCompletions(
      items.map((item) => item.completedAt),
      DateTime.now(),
      restDays: _restDays(ref),
      startedAt: ref
          .watch(AppProviders.profileControllerProvider)
          .asData
          ?.value
          .profile
          ?.createdAt,
    );
    final ember = context.semanticColors.ember;
    return HomeCard(
      key: const Key('home_streak_tile'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                OutlinedSvgAssets.fire,
                width: AppSizing.iconS,
                height: AppSizing.iconS,
                colorFilter: ColorFilter.mode(ember, BlendMode.srcIn),
              ),
              AppWhiteSpace.wSnug,
              Flexible(
                child: Text(
                  HomeStrings.dayStreak,
                  style: AppTextStyles.labelSm.copyWith(
                    color: ember,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          AppWhiteSpace.hSnug,
          Text(
            '${summary.streak}',
            style: AppTextStyles.displayStat.copyWith(
              color: context.colorScheme.onSurface,
            ),
          ),
          AppWhiteSpace.hSnug,
          Semantics(
            label: HomeStrings.streakSemantics(
              summary.trainedDays,
              summary.restDays,
            ),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < summary.lastSevenDays.length; i++) ...[
                    if (i > 0) AppWhiteSpace.wXs,
                    Expanded(
                      child: Container(
                        height: AppSizing.homeStreakSegmentHeight,
                        decoration: BoxDecoration(
                          color: switch (summary.lastSevenDays[i]) {
                            HomeStreakDay.trained => ember,
                            HomeStreakDay.rest =>
                              context.semanticColors.emberSoft,
                            HomeStreakDay.missed || HomeStreakDay.notStarted =>
                              context.semanticColors.surface2,
                          },
                          border: summary.lastSevenDays[i] == HomeStreakDay.rest
                              ? Border.all(
                                  color: ember,
                                  width: AppSizing.homeStreakRestBorder,
                                )
                              : null,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeVolumeTile extends ConsumerWidget {
  const HomeVolumeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(
      AnalyticsViewProviders.dataProvider((
        range: AnalyticsRange.fourWeeks,
        exerciseId: null,
      )),
    );
    final units = ref.watch(AnalyticsViewProviders.unitsProvider);
    final scheme = context.colorScheme;
    final hasError = data.hasError || units.hasError;
    final isLoading = !hasError && (data.isLoading || units.isLoading);

    InlineSpan? value;
    String message;
    Color messageColor = scheme.onSurfaceVariant;
    if (hasError) {
      message = AppErrorStrings.analyticsLoadFailed;
    } else if (isLoading) {
      message = AppStrings.loading;
    } else {
      final view = data.requireValue;
      final unit = units.requireValue;
      final current = view.currentWeekVolume ?? 0;
      value = TextSpan(
        children: [
          TextSpan(
            text: AnalyticsFormat.number(
              unit.toDisplayWeight(current),
              digits: 0,
            ),
          ),
          TextSpan(
            text: ' ${unit.weightUnit} ${AnalyticsStrings.volumeUnit}',
            style: AppTextStyles.bodyLg.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
      final change = view.weekChangePercent;
      if (view.currentWeekVolume == null) {
        message = HomeStrings.noVolumeThisWeek;
      } else if (change == null) {
        message = AnalyticsStrings.volumeHint;
      } else {
        message = HomeStrings.volumeChange(
          change >= 0 ? HomeStrings.volumeUp : HomeStrings.volumeDown,
          AnalyticsFormat.number(change.abs(), digits: 0),
        );
        messageColor = change >= 0
            ? context.semanticColors.blueText
            : context.semanticColors.ember;
      }
    }

    return HomeCard(
      key: const Key('home_volume_signal'),
      onTap: () => context.goNamed(AppRoutes.analytics().name),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.volumeThisWeek,
            style: AppTextStyles.labelSm.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          AppWhiteSpace.hSnug,
          if (value != null)
            Text.rich(
              value,
              style: AppTextStyles.displayStat.copyWith(
                color: scheme.onSurface,
              ),
            ),
          if (value != null) AppWhiteSpace.hSnug,
          Text(
            message,
            style: AppTextStyles.labelSm.copyWith(
              color: messageColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (hasError)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => AnalyticsViewProviders.refresh(ref),
                child: const Text(AppStrings.retry),
              ),
            ),
        ],
      ),
    );
  }
}

/// Plateau status. Alerts use the Ember surface; quiet states stay neutral.
class HomePlateauCard extends ConsumerWidget {
  const HomePlateauCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evaluations = ref.watch(PlateauProviders.evaluationsProvider);
    final flagged =
        evaluations.asData?.value
            .where((e) => e.outcome == PlateauOutcome.plateau)
            .length ??
        0;
    final alert =
        flagged > 0 && !evaluations.hasError && !evaluations.isLoading;
    final message = evaluations.when(
      loading: () => AppStrings.loading,
      error: (_, _) => AppErrorStrings.plateauLoadFailed,
      data: (values) {
        if (flagged > 0) return HomeStrings.plateauCount(flagged);
        if (values.isEmpty ||
            values.every(
              (e) =>
                  e.outcome == PlateauOutcome.insufficientHistory ||
                  e.outcome == PlateauOutcome.unsupported,
            )) {
          return AnalyticsStrings.plateauMinimum;
        }
        if (values.any((e) => e.outcome == PlateauOutcome.unknownContext)) {
          return AnalyticsStrings.unknownPlateauContext;
        }
        if (values.any((e) => e.outcome == PlateauOutcome.deload)) {
          return AnalyticsStrings.deloadPaused;
        }
        return HomeStrings.noPlateauAlerts;
      },
    );
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    final accent = alert ? semantic.ember : semantic.blueText;
    void openStats() => context.goNamed(AppRoutes.analytics().name);

    return HomeCard(
      key: const Key('home_plateau_signal'),
      color: alert ? semantic.emberSoft : null,
      bordered: !alert,
      onTap: openStats,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSizing.homeAlertIconTile,
            height: AppSizing.homeAlertIconTile,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: alert ? scheme.surfaceContainerLowest : semantic.surface2,
              borderRadius: BorderRadius.circular(AppRadius.input),
            ),
            child: SvgPicture.asset(
              alert
                  ? OutlinedSvgAssets.exclamationTriangle
                  : OutlinedSvgAssets.arrowTrendingUp,
              width: AppSizing.iconS,
              height: AppSizing.iconS,
              colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
            ),
          ),
          AppWhiteSpace.wControlGap,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert ? AppStrings.plateauAlert : HomeStrings.plateauChecks,
                  style: AppTextStyles.labelMd.copyWith(
                    color: alert ? semantic.ember : scheme.onSurface,
                  ),
                ),
                AppWhiteSpace.hXs,
                Text(
                  message,
                  style: AppTextStyles.bodySm.copyWith(
                    color: alert ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
                if (evaluations.hasError)
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(PlateauProviders.evaluationsProvider),
                    child: const Text(AppStrings.retry),
                  ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: HomeStrings.openPlateauDetails,
            child: SizedBox(
              width: AppSizing.homeAlertActionSize,
              height: AppSizing.homeAlertActionSize,
              child: Center(
                child: SvgPicture.asset(
                  OutlinedSvgAssets.chevronRight,
                  width: AppSizing.iconS,
                  height: AppSizing.iconS,
                  colorFilter: ColorFilter.mode(
                    alert ? semantic.ember : scheme.onSurfaceVariant,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
