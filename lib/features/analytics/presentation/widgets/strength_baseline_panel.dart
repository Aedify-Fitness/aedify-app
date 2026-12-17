import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/strength_baseline_providers.dart';
import 'package:aedify/features/analytics/domain/strength_baseline.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StrengthBaselinePanel extends ConsumerWidget {
  const StrengthBaselinePanel({
    super.key,
    required this.unit,
    this.exerciseId,
    this.onExercise,
  });
  final PreferredUnit unit;
  final int? exerciseId;
  final ValueChanged<int>? onExercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(StrengthBaselineProviders.baselines)
      .when(
        loading: () => const AnalyticsLoading(),
        error: (_, _) => AnalyticsMessage(
          message: AppErrorStrings.analyticsLoadFailed,
          error: true,
          action: AppStrings.retry,
          onAction: () => ref.invalidate(StrengthBaselineProviders.baselines),
        ),
        data: (all) {
          final selected = all
              .where((b) => exerciseId == null || b.exerciseId == exerciseId)
              .toList();
          if (selected.isEmpty) return const SizedBox.shrink();
          return AnalyticsPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AnalyticsSectionTitle(AnalyticsStrings.startingStrength),
                AppWhiteSpace.hSm,
                Text(
                  AnalyticsStrings.startingStrengthHint,
                  style: AnalyticsStyles.small(context),
                ),
                for (final baseline in selected)
                  _BaselineEntry(
                    baseline: baseline,
                    unit: unit,
                    onExercise: onExercise,
                  ),
              ],
            ),
          );
        },
      );
}

class _BaselineEntry extends StatelessWidget {
  const _BaselineEntry({
    required this.baseline,
    required this.unit,
    this.onExercise,
  });
  final StrengthBaseline baseline;
  final PreferredUnit unit;
  final ValueChanged<int>? onExercise;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(baseline.exerciseName, style: AnalyticsStyles.body(context)),
          AppWhiteSpace.hXs,
          Text(
            AnalyticsFormat.weight(baseline.weightKg, unit),
            style: AnalyticsStyles.label(context),
          ),
          Text(
            '${AnalyticsStrings.userEnteredMax} · ${AnalyticsFormat.date(baseline.recordedAt)}',
            style: AnalyticsStyles.small(context),
          ),
          if (onExercise != null) ...[
            AppWhiteSpace.hXs,
            Text(
              AnalyticsStrings.viewStrengthHistory,
              style: AnalyticsStyles.small(context),
            ),
          ],
        ],
      ),
    );
    return onExercise == null
        ? content
        : InkWell(
            key: ValueKey('strength_baseline_${baseline.exerciseId}'),
            onTap: () => onExercise!(baseline.exerciseId),
            child: content,
          );
  }
}
