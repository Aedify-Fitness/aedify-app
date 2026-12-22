import 'package:aedify/features/programmes/application/programme_review_summary.dart';
import 'package:aedify/features/programmes/domain/programme_builder_draft.dart';
import 'package:aedify/features/programmes/domain/programme_training_block_draft.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Step 5 (design `ProgBuildReview`): hero with KPIs, phases, weekly
/// workload and the local-only note.
class ProgrammeBuilderReview extends StatelessWidget {
  const ProgrammeBuilderReview({
    super.key,
    required this.draft,
    required this.summary,
  });

  final ProgrammeBuilderDraft draft;
  final ProgrammeReviewSummary summary;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('programme_review'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ProgrammeStepIntro(
        title: ProgrammeBuilderStrings.reviewTitle,
        subtitle: ProgrammeBuilderStrings.reviewSubtitle,
      ),
      const SizedBox(height: AppProgrammeV2Tokens.gap),
      _Hero(draft: draft, summary: summary),
      const SizedBox(height: AppProgrammeV2Tokens.gap),
      _Architecture(summary: summary),
      const SizedBox(height: AppProgrammeV2Tokens.gap),
      _Workload(summary: summary),
      const SizedBox(height: AppProgrammeV2Tokens.gap),
      const _PrivateNote(),
    ],
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.draft, required this.summary});

  final ProgrammeBuilderDraft draft;
  final ProgrammeReviewSummary summary;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Container(
      key: const ValueKey('programme_review_hero'),
      padding: const EdgeInsets.all(AppReviewV2Tokens.heroPadding),
      decoration: BoxDecoration(
        color: cs.onSurface,
        borderRadius: BorderRadius.circular(AppReviewV2Tokens.heroRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ProgrammeBuilderStrings.heroMeta(
              summary.goalLabel,
              summary.weekCount,
            ),
            style: AppTextStyles.labelSm.copyWith(
              fontWeight: FontWeight.w400,
              color: cs.surface.withValues(alpha: AppReviewV2Tokens.muted),
            ),
          ),
          AppWhiteSpace.hXs,
          Text(
            draft.name,
            style: AppTextStyles.headlineMd.copyWith(color: cs.surface),
          ),
          AppWhiteSpace.hRoomy,
          Row(
            children: [
              Expanded(
                child: _Kpi(
                  label: ProgrammeBuilderStrings.daysPerWeek,
                  value: ProgrammeBuilderStrings.days(
                    summary.minDaysPerWeek,
                    summary.maxDaysPerWeek,
                  ),
                ),
              ),
              AppWhiteSpace.wSm,
              Expanded(
                child: _Kpi(
                  label: ProgrammeBuilderStrings.workouts,
                  value: ProgrammeBuilderStrings.unique(
                    summary.uniqueWorkoutCount,
                  ),
                ),
              ),
              AppWhiteSpace.wSm,
              Expanded(
                child: _Kpi(
                  label: ProgrammeBuilderStrings.deload,
                  value: ProgrammeBuilderStrings.deloadWeeks(
                    summary.deloadWeekCount,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.compact),
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: AppReviewV2Tokens.tile),
        borderRadius: BorderRadius.circular(AppProgrammeV2Tokens.fieldRadius),
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSm.copyWith(
                fontSize: AppFontSizes.xs,
                fontWeight: FontWeight.w400,
                color: cs.surface.withValues(alpha: AppReviewV2Tokens.muted),
              ),
            ),
            AppWhiteSpace.hXxs,
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                style: AppTextStyles.titleMd.copyWith(color: cs.surface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Architecture extends StatelessWidget {
  const _Architecture({required this.summary});

  final ProgrammeReviewSummary summary;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return ProgrammeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ProgrammeBuilderStrings.architecture,
            style: AppTextStyles.bodyMd.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
          if (summary.blocks.isEmpty) ...[
            AppWhiteSpace.hControlGap,
            Text(
              ProgrammeBuilderStrings.noBlocksYet,
              style: AppTextStyles.labelSm.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          for (var i = 0; i < summary.blocks.length; i++) ...[
            AppWhiteSpace.hControlGap,
            IntrinsicHeight(
              key: ValueKey(
                'programme_review_block_${summary.blocks[i].block.id}',
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: AppSpacing.snug,
                    decoration: BoxDecoration(
                      color:
                          summary.blocks[i].block.focus ==
                              TrainingBlockFocus.deload
                          ? semantic.iris
                          : i.isEven
                          ? semantic.blueText
                          : cs.primary,
                      borderRadius: BorderRadius.circular(AppSpacing.xxs),
                    ),
                  ),
                  AppWhiteSpace.wMd,
                  Expanded(
                    child: _Phase(preview: summary.blocks[i], number: i + 1),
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

class _Phase extends StatelessWidget {
  const _Phase({required this.preview, required this.number});

  final ProgrammeReviewBlock preview;
  final int number;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final block = preview.block;
    final names = [
      ...preview.exerciseNames,
      if (preview.remainingExercises > 0)
        AppStrings.programmeReviewMoreExercises(preview.remainingExercises),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                AppStrings.programmeReviewPhaseName(number, block.name),
                style: AppTextStyles.bodyMd.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
            ),
            AppWhiteSpace.wSm,
            Text(
              AppStrings.trainingBlockWeekRange(
                preview.firstWeek,
                preview.lastWeek,
              ),
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w400,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
        AppWhiteSpace.hXxs,
        Text(
          ProgrammeBuilderStrings.phaseMeta(
            block.focus.label,
            block.progressionNotes,
          ),
          style: AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w400,
            color: cs.onSurfaceVariant,
          ),
        ),
        if (names.isNotEmpty) ...[
          AppWhiteSpace.hXs,
          Text(
            names.join(' · '),
            style: AppTextStyles.labelSm.copyWith(
              fontWeight: FontWeight.w500,
              color: cs.onSurface,
            ),
          ),
        ],
      ],
    );
  }
}

class _Workload extends StatelessWidget {
  const _Workload({required this.summary});

  final ProgrammeReviewSummary summary;

  static double _barGap(int weeks) =>
      weeks > 12 ? AppSpacing.xxs : AppSpacing.snug;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final sets = summary.weeklySets;
    final max = summary.maxWeeklySets;
    return ProgrammeCard(
      key: const ValueKey('programme_review_workload'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: AppSpacing.sm,
            children: [
              Text(
                ProgrammeBuilderStrings.workload,
                style: AppTextStyles.bodyMd.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
              Text(
                ProgrammeBuilderStrings.workloadUnit,
                style: AppTextStyles.labelSm.copyWith(
                  fontSize: AppFontSizes.xs,
                  fontWeight: FontWeight.w400,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          AppWhiteSpace.hCompact,
          if (sets.isNotEmpty)
            Semantics(
              label: ProgrammeBuilderStrings.workloadSemantics(
                sets,
                summary.deloadWeeks,
              ),
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: AppReviewV2Tokens.barMax,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < sets.length; i++) ...[
                          if (i > 0) SizedBox(width: _barGap(sets.length)),
                          Expanded(
                            child: Container(
                              height: max == 0
                                  ? AppReviewV2Tokens.barMin
                                  : (sets[i] / max * AppReviewV2Tokens.barMax)
                                        .clamp(
                                          AppReviewV2Tokens.barMin,
                                          AppReviewV2Tokens.barMax,
                                        ),
                              decoration: BoxDecoration(
                                color: summary.deloadWeeks.contains(i)
                                    ? semantic.iris
                                    : sets[i] == max
                                    ? cs.primary
                                    : semantic.blueText,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(AppSpacing.snug),
                                  bottom: Radius.circular(
                                    AppReviewV2Tokens.barFoot,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AppWhiteSpace.hXs,
                  Row(
                    children: [
                      for (var i = 0; i < sets.length; i++) ...[
                        if (i > 0) SizedBox(width: _barGap(sets.length)),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              ProgrammeBuilderStrings.weekPill(i + 1),
                              style: AppTextStyles.labelSm.copyWith(
                                fontSize: AppFontSizes.tag,
                                fontWeight: FontWeight.w400,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          AppWhiteSpace.hCompact,
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: semantic.line)),
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _FactRow(
                    label: summary.hasRirEstimates
                        ? AppStrings.programmeAverageEstimatedRpe
                        : ProgrammeBuilderStrings.intensity,
                    value:
                        summary.averageTargetRpe?.toStringAsFixed(1) ??
                        AppStrings.programmeTargetsNotSet,
                  ),
                  if (summary.hasRirEstimates) ...[
                    AppWhiteSpace.hXxs,
                    Text(
                      AppStrings.programmeRirEstimateHint,
                      style: AppTextStyles.labelSm.copyWith(
                        fontSize: AppFontSizes.xs,
                        fontWeight: FontWeight.w400,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                  AppWhiteSpace.hXs,
                  _FactRow(
                    label: ProgrammeBuilderStrings.averageSets,
                    value: sets.isEmpty
                        ? AppStrings.programmeTargetsNotSet
                        : summary.averageWeeklySets.toStringAsFixed(1),
                  ),
                  if (sets.isNotEmpty) ...[
                    AppWhiteSpace.hXxs,
                    Text(
                      AppStrings.programmeReviewBusiestWeek(max),
                      style: AppTextStyles.labelSm.copyWith(
                        fontSize: AppFontSizes.xs,
                        fontWeight: FontWeight.w400,
                        color: cs.onSurfaceVariant,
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

class _FactRow extends StatelessWidget {
  const _FactRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w400,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: AppTextStyles.labelSm.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivateNote extends StatelessWidget {
  const _PrivateNote();

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return ProgrammeCard(
      radius: AppProgrammeV2Tokens.rowRadius,
      padding: const EdgeInsets.symmetric(
        horizontal: AppProgrammeV2Tokens.cardPadding,
        vertical: AppProgrammeV2Tokens.cardVertical,
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            OutlinedSvgAssets.lockClosed,
            width: AppSizing.iconMd,
            height: AppSizing.iconMd,
            colorFilter: ColorFilter.mode(cs.onSurfaceVariant, BlendMode.srcIn),
          ),
          AppWhiteSpace.wMd,
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: ProgrammeBuilderStrings.privateLocal,
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  const TextSpan(
                    text: ProgrammeBuilderStrings.privateLocalBody,
                  ),
                ],
              ),
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w400,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
