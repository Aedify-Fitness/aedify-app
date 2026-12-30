import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/presentation/widgets/stats_sheets.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/features/plateau_detection/domain/plateau_evaluation.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AnalyticsPlateauPanel extends ConsumerWidget {
  const AnalyticsPlateauPanel({
    super.key,
    this.names = const {},
    this.exerciseId,
    this.onExercise,
    this.leadingGap = AppSpacing.zero,
  });

  /// Space above the cards, applied only when a card is shown.
  final double leadingGap;
  final Map<int, String> names;
  final int? exerciseId;
  final ValueChanged<int>? onExercise;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(PlateauProviders.evaluationsProvider)
      .when(
        loading: () => const SizedBox.shrink(),
        error: (_, _) => AnalyticsMessage(
          message: AppErrorStrings.plateauLoadFailed,
          error: true,
          action: AppStrings.retry,
          onAction: () => ref.invalidate(PlateauProviders.evaluationsProvider),
        ),
        data: (evaluations) {
          final selected = evaluations
              .where(
                (item) => exerciseId == null
                    ? item.outcome == PlateauOutcome.plateau
                    : item.exerciseId == exerciseId,
              )
              .toList();
          if (selected.isEmpty) {
            // The overview shows plateau cards only when one is flagged.
            return exerciseId == null
                ? const SizedBox.shrink()
                : Text(
                    AnalyticsStrings.plateauMinimum,
                    style: AnalyticsStyles.small(context),
                  );
          }
          return Padding(
            padding: EdgeInsets.only(top: leadingGap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, evaluation) in selected.indexed) ...[
                  if (index > 0) AppWhiteSpace.hSm,
                  _PlateauCard(
                    evaluation: evaluation,
                    name:
                        names[evaluation.exerciseId] ??
                        WorkoutHistoryStrings.exerciseReference(
                          evaluation.exerciseId,
                        ),
                    // Review shows the evidence first; its "See full
                    // history" opens the exercise.
                    onReview: onExercise == null
                        ? null
                        : () => AppSheetPanel.show<void>(
                            context,
                            PlateauEvidenceSheet(
                              exerciseId: evaluation.exerciseId,
                              name:
                                  names[evaluation.exerciseId] ??
                                  WorkoutHistoryStrings.exerciseReference(
                                    evaluation.exerciseId,
                                  ),
                              onHistory: () =>
                                  onExercise!(evaluation.exerciseId),
                            ),
                          ),
                  ),
                ],
              ],
            ),
          );
        },
      );
}

class _PlateauCard extends ConsumerWidget {
  const _PlateauCard({
    required this.evaluation,
    required this.name,
    this.onReview,
  });
  final PlateauEvaluation evaluation;
  final String name;
  final VoidCallback? onReview;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final action = ref.watch(
      PlateauProviders.dismissalProvider(evaluation.exerciseId),
    );
    final message = switch (evaluation.outcome) {
      PlateauOutcome.plateau => AnalyticsStrings.plateauHint,
      PlateauOutcome.dismissed => AnalyticsStrings.plateauDismissed,
      PlateauOutcome.deload => AnalyticsStrings.deloadPaused,
      PlateauOutcome.unknownContext => AnalyticsStrings.unknownPlateauContext,
      PlateauOutcome.inactive => AnalyticsStrings.inactivePlateau,
      PlateauOutcome.unsupported => AnalyticsStrings.unsupportedPlateau,
      PlateauOutcome.progressing ||
      PlateauOutcome.insufficientHistory => AnalyticsStrings.plateauMinimum,
    };
    final plateau = evaluation.outcome == PlateauOutcome.plateau;
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final accent = plateau ? semantic.ember : cs.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: plateau ? semantic.emberSoft : cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppStatsTokens.cardRadius),
        border: plateau ? null : Border.all(color: semantic.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppStatsTokens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxxs),
                  child: SvgPicture.asset(
                    OutlinedSvgAssets.trendLine,
                    width: AppStatsTokens.plateauIconSize,
                    height: AppStatsTokens.plateauIconSize,
                    colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
                  ),
                ),
                AppWhiteSpace.wSm,
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      plateau
                          ? StatsStrings.reviewTitle(
                              AnalyticsStrings.reviewPlateau,
                              name,
                            )
                          : name,
                      style: AppTextStyles.labelMd.copyWith(color: accent),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppStatsTokens.plateauGap),
            Text(
              message,
              style: AppTextStyles.bodySm.copyWith(
                height: 21 / 14,
                color: cs.onSurface,
              ),
            ),
            if (plateau) ...[
              if (evaluation.reasons.contains(PlateauReason.missedTargets) ||
                  evaluation.reasons.contains(PlateauReason.highEffort)) ...[
                const SizedBox(height: AppStatsTokens.plateauGap),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (evaluation.reasons.contains(
                      PlateauReason.missedTargets,
                    ))
                      const AnalyticsTag(AnalyticsStrings.targetMisses),
                    if (evaluation.reasons.contains(PlateauReason.highEffort))
                      const AnalyticsTag(AnalyticsStrings.highEffort),
                  ],
                ),
              ],
              if (action.hasError) ...[
                const SizedBox(height: AppStatsTokens.plateauGap),
                Text(
                  AppErrorStrings.plateauDismissFailed,
                  style: AppTextStyles.bodySm.copyWith(color: cs.error),
                ),
              ],
              const SizedBox(height: AppStatsTokens.plateauGap),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (onReview != null)
                    FilledButton(
                      key: ValueKey('plateau_review_${evaluation.exerciseId}'),
                      onPressed: onReview,
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.surfaceContainerLowest,
                        foregroundColor: cs.onSurface,
                        minimumSize: const Size(
                          AppSizing.minTouchTarget,
                          AppStatsTokens.buttonHeight,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.roomy,
                        ),
                        shape: const StadiumBorder(),
                        textStyle: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.sm,
                        ),
                      ),
                      child: const Text(StatsStrings.reviewSessions),
                    ),
                  TextButton(
                    key: ValueKey('plateau_dismiss_${evaluation.exerciseId}'),
                    onPressed: action.isLoading
                        ? null
                        : () => ref
                              .read(
                                PlateauProviders.dismissalProvider(
                                  evaluation.exerciseId,
                                ).notifier,
                              )
                              .dismiss(),
                    style: TextButton.styleFrom(
                      foregroundColor: semantic.ember,
                      minimumSize: const Size(
                        AppSizing.minTouchTarget,
                        AppStatsTokens.buttonHeight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.controlGap,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.sm,
                      ),
                    ),
                    child: Text(
                      action.isLoading
                          ? AppStrings.loading
                          : AnalyticsStrings.dismissalHint,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
