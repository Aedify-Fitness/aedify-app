import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/presentation/generation_labels.dart';
import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// One exercise of a draft with its warm-up and working sets. Tapping edits.
class GeneratedExerciseCard extends StatelessWidget {
  const GeneratedExerciseCard({
    super.key,
    required this.exercise,
    required this.units,
    required this.showsRole,
    required this.onTap,
  });

  final GeneratedExercise exercise;
  final PreferredUnit units;
  final bool showsRole;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final role = exercise.role;
    final rest = exercise.workingSets
        .map((set) => set.restSeconds)
        .nonNulls
        .firstOrNull;
    final loadNote = exercise.workingSets
        .map((set) => set.loadSelectionNote)
        .nonNulls
        .firstOrNull;
    final details = [
      if (rest != null && rest > 0) AiGenerationStrings.rest(rest),
      if (exercise.tempo != null) AiGenerationStrings.tempo(exercise.tempo!),
    ];
    return Semantics(
      button: true,
      hint: AiGenerationStrings.editExercise,
      child: ProgrammeCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (exercise.superset != null || (showsRole && role != null)) ...[
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  if (exercise.superset case final group?)
                    AppValueBadge(label: group.label, tone: AppRowValueTone.on),
                  if (showsRole && role != null)
                    AppQuietChip(label: GenerationLabels.role(role)),
                ],
              ),
              AppWhiteSpace.hSm,
            ],
            Text(
              exercise.name,
              style: AppTextStyles.titleMd.copyWith(color: cs.onSurface),
            ),
            for (final type in SetType.values)
              _SetLines(
                label: type == SetType.warmup
                    ? AiGenerationStrings.warmupSet
                    : AiGenerationStrings.workingSet,
                sets: [
                  for (final set in exercise.sets)
                    if (set.setType == type) set,
                ],
                units: units,
              ),
            if (details.isNotEmpty) _Detail(details.join(' · ')),
            if (loadNote != null) _Detail(loadNote),
            for (final cue in exercise.cues) _Detail(cue),
            if (exercise.substitutionNote case final note?) _Detail(note),
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Text(
      text,
      style: AppTextStyles.bodySm.copyWith(
        color: context.colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _SetLines extends StatelessWidget {
  const _SetLines({
    required this.label,
    required this.sets,
    required this.units,
  });

  final String label;
  final List<SetPrescriptionDraft> sets;
  final PreferredUnit units;

  @override
  Widget build(BuildContext context) {
    if (sets.isEmpty) return const SizedBox.shrink();
    final cs = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.labelSm.copyWith(color: cs.onSurfaceVariant),
          ),
          for (final line in GenerationLabels.setLines(sets, units))
            Text(
              line,
              style: AppTextStyles.bodyMd.copyWith(
                fontFamily: AppTextStyles.interTight,
                color: cs.onSurface,
              ),
            ),
        ],
      ),
    );
  }
}
