import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/home/home_strings.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/features/plateau_detection/domain/plateau_evaluation.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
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

/// Live, local summaries backed by the same providers as Stats.
class HomeTrainingSignals extends ConsumerWidget {
  const HomeTrainingSignals({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evaluations = ref.watch(PlateauProviders.evaluationsProvider);
    final data = ref.watch(
      AnalyticsViewProviders.dataProvider((
        range: AnalyticsRange.fourWeeks,
        exerciseId: null,
      )),
    );
    final units = ref.watch(AnalyticsViewProviders.unitsProvider);
    final flagged =
        evaluations.asData?.value
            .where((e) => e.outcome == PlateauOutcome.plateau)
            .length ??
        0;
    final plateauMessage = evaluations.when(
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
    String? volume;
    String volumeMessage;
    if (data.hasError || units.hasError) {
      volumeMessage = AppErrorStrings.analyticsLoadFailed;
    } else if (data.isLoading || units.isLoading) {
      volumeMessage = AppStrings.loading;
    } else {
      final current = data.requireValue.currentWeekVolume;
      volumeMessage = current == null
          ? HomeStrings.noVolumeThisWeek
          : AnalyticsStrings.volumeHint;
      volume = AnalyticsFormat.weight(
        current ?? 0,
        units.requireValue,
        volume: true,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SignalCard(
          key: const Key('home_plateau_signal'),
          title: flagged > 0 && !evaluations.hasError && !evaluations.isLoading
              ? AppStrings.plateauAlert
              : HomeStrings.plateauChecks,
          message: plateauMessage,
          alert: flagged > 0 && !evaluations.hasError && !evaluations.isLoading,
          icon: OutlinedSvgAssets.arrowRight,
          onRetry: evaluations.hasError
              ? () => ref.invalidate(PlateauProviders.evaluationsProvider)
              : null,
        ),
        AppWhiteSpace.hXl,
        _SignalCard(
          key: const Key('home_volume_signal'),
          title: AppStrings.volumeThisWeek,
          value: volume,
          message: volumeMessage,
          icon: OutlinedSvgAssets.materialAnalytics,
          onRetry: data.hasError || units.hasError
              ? () => AnalyticsViewProviders.refresh(ref)
              : null,
        ),
      ],
    );
  }
}

class _SignalCard extends StatelessWidget {
  const _SignalCard({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    this.value,
    this.alert = false,
    this.onRetry,
  });
  final String title;
  final String message;
  final String icon;
  final String? value;
  final bool alert;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final foreground = alert ? scheme.onErrorContainer : scheme.onSurface;
    return Material(
      color: alert ? scheme.errorContainer : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.goNamed(AppRoutes.analytics().name),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    icon,
                    width: AppSizing.iconMd,
                    height: AppSizing.iconMd,
                    colorFilter: ColorFilter.mode(
                      alert ? foreground : scheme.secondary,
                      BlendMode.srcIn,
                    ),
                  ),
                  AppWhiteSpace.wMd,
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.labelMd.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
              if (value != null) ...[
                AppWhiteSpace.hSm,
                Text(
                  value!,
                  style: AppTextStyles.headlineMd.copyWith(color: foreground),
                ),
              ],
              AppWhiteSpace.hSm,
              Text(
                message,
                style: AppTextStyles.bodyMd.copyWith(
                  color: alert ? foreground : scheme.onSurfaceVariant,
                ),
              ),
              AppWhiteSpace.hSm,
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  TextButton(
                    onPressed: () =>
                        context.goNamed(AppRoutes.analytics().name),
                    child: const Text(HomeStrings.viewStats),
                  ),
                  if (onRetry != null)
                    TextButton(
                      onPressed: onRetry,
                      child: const Text(AppStrings.retry),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
