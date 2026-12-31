import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/domain/programme_expander.dart';
import 'package:aedify/features/ai_generation/presentation/generation_labels.dart';
import 'package:aedify/features/ai_generation/presentation/widgets/generation_parts.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Every week as it will be saved, one at a time.
class GeneratedScheduleTab extends StatefulWidget {
  const GeneratedScheduleTab({super.key, required this.draft});

  final GeneratedProgrammeDraft draft;

  @override
  State<GeneratedScheduleTab> createState() => _GeneratedScheduleTabState();
}

class _GeneratedScheduleTabState extends State<GeneratedScheduleTab> {
  static const _expander = ProgrammeExpander();

  late List<ExpandedWeek> _weeks = _expander.expand(widget.draft);
  int _index = 0;

  @override
  void didUpdateWidget(GeneratedScheduleTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.draft, widget.draft)) return;
    _weeks = _expander.expand(widget.draft);
    _index = _index.clamp(0, _weeks.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final week = _weeks[_index];
    final type = GenerationLabels.week(week.type);
    final muted = AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GenerationStepper(
          id: 'review_week',
          label: week.phaseName ?? AiGenerationStrings.schedule,
          value: AiGenerationStrings.weekOf(week.number, _weeks.length),
          lessLabel: AiGenerationStrings.previousWeek,
          moreLabel: AiGenerationStrings.nextWeek,
          onLess: _index == 0 ? null : () => setState(() => _index--),
          onMore: _index == _weeks.length - 1
              ? null
              : () => setState(() => _index++),
        ),
        if (type != null) ...[
          AppWhiteSpace.hSm,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppValueBadge(label: type, tone: AppRowValueTone.on),
          ),
        ],
        if (week.goal case final goal?) ...[
          AppWhiteSpace.hSm,
          Text(goal, style: muted),
        ],
        for (final day in week.days) ...[
          AppWhiteSpace.hSm,
          ProgrammeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(day.day.fullDisplayLabel, style: muted),
                Text(
                  day.workout.name,
                  style: AppTextStyles.titleMd.copyWith(color: cs.onSurface),
                ),
                for (final exercise in day.workout.exercises) ...[
                  AppWhiteSpace.hSm,
                  Text(
                    exercise.name,
                    style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
                  ),
                  for (final line in GenerationLabels.setLines(
                    exercise.workingSets,
                    widget.draft.units,
                  ))
                    Text(
                      line,
                      style: muted.copyWith(
                        fontFamily: AppTextStyles.interTight,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// How the program progresses, and when it eases off.
class GeneratedPlanTab extends StatelessWidget {
  const GeneratedPlanTab({super.key, required this.draft});

  final GeneratedProgrammeDraft draft;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Section(AiGenerationStrings.progression, [
        if (draft.periodisation case final model?)
          GenerationLabels.periodisationName(model),
        ..._progression(),
        AiGenerationStrings.missedReps,
      ]),
      _Section(AiGenerationStrings.deloads, [
        draft.deloadWeeks.isEmpty
            ? AiGenerationStrings.noDeloads
            : AiGenerationStrings.deloadWeeks(draft.deloadWeeks),
        ?draft.deload.note,
      ]),
      if (draft.guidance != null || draft.notes.isNotEmpty)
        _Section(AiGenerationStrings.notes, [?draft.guidance, ...draft.notes]),
    ],
  );

  /// Uses the same limits as the schedule, so both show the same steps.
  List<String> _progression() {
    final lines = <String>{};
    for (final rule in draft.progression) {
      var upper = rule.upperIncrementKg;
      var lower = rule.lowerIncrementKg;
      if (draft.isBeginner) {
        upper = upper.clamp(0, ProgrammeExpander.beginnerUpperKg);
        lower = lower.clamp(0, ProgrammeExpander.beginnerLowerKg);
      }
      if (upper > 0 || lower > 0) {
        lines.add(_steps(upper, lower));
      } else if (rule.type == 'double_progression') {
        lines.add(AiGenerationStrings.progressByReps);
      }
      if (rule.condition case final condition?) lines.add(condition);
      if (rule.accessoryAction case final action?) lines.add(action);
    }
    if (draft.request.beginnerPath == BeginnerPath.a &&
        !draft.progression.any(
          (rule) => rule.upperIncrementKg > 0 || rule.lowerIncrementKg > 0,
        )) {
      lines.add(
        _steps(
          ProgrammeExpander.beginnerUpperKg,
          ProgrammeExpander.beginnerLowerKg,
        ),
      );
    }
    return lines.toList();
  }

  String _steps(double upper, double lower) => AiGenerationStrings.increments(
    WeightFormatter.label(upper, draft.units),
    WeightFormatter.label(lower, draft.units),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.lines);

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: ProgrammeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.titleMd.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
          for (final line in lines) ...[
            AppWhiteSpace.hXs,
            Text(
              line,
              style: AppTextStyles.bodySm.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
