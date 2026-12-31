import 'package:aedify/features/ai_generation/application/draft_swap_choices.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/application/generation_providers.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise_edit.dart';
import 'package:aedify/features/ai_generation/presentation/generation_labels.dart';
import 'package:aedify/features/ai_generation/presentation/widgets/generation_parts.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/swap_exercise_sheet.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Simple changes to one exercise of a draft. Nothing changes until Apply.
class GeneratedExerciseSheet extends ConsumerStatefulWidget {
  const GeneratedExerciseSheet({
    super.key,
    required this.workoutKey,
    required this.exercise,
    required this.units,
    required this.usedExerciseIds,
    required this.equipment,
  });

  final String workoutKey;
  final GeneratedExercise exercise;
  final PreferredUnit units;

  /// Exercises already in the workout, left out when swapping.
  final Set<int> usedExerciseIds;

  /// Equipment the draft was made for.
  final Set<EquipmentTag> equipment;

  @override
  ConsumerState<GeneratedExerciseSheet> createState() =>
      _GeneratedExerciseSheetState();
}

class _GeneratedExerciseSheetState
    extends ConsumerState<GeneratedExerciseSheet> {
  late GeneratedExercise _exercise = widget.exercise;
  late final _weight = TextEditingController(text: _weightText);

  String get _weightText => WeightFormatter.input(
    GeneratedExerciseEdit.topWeight(_exercise),
    widget.units,
  );

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  void _change(GeneratedExercise exercise) =>
      setState(() => _exercise = exercise);

  Future<void> _swap() async {
    final choice = await SwapExerciseSheet.show(
      context,
      exerciseId: _exercise.exerciseId,
      excludedExerciseIds: widget.usedExerciseIds,
      choices: DraftSwapChoices.provider((
        exerciseId: _exercise.exerciseId,
        equipment: widget.equipment,
      )),
    );
    if (!mounted) return;
    int? id;
    switch (choice) {
      case SwapToExercise(:final exercise):
        id = exercise.id;
      case SwapSearchAll():
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => AddExerciseBottomSheet(
            excludedExerciseIds: widget.usedExerciseIds,
            onSelectExercises: (chosen) => id = chosen.firstOrNull?.exerciseId,
          ),
        );
      case null:
        return;
    }
    if (id == null || !mounted) return;
    final swapped = await ref
        .read(GenerationProviders.draft.notifier)
        .swapped(_exercise, id!);
    if (swapped == null || !mounted) return;
    _change(swapped);
    _weight.text = _weightText;
  }

  void _remove() {
    final removed = ref
        .read(GenerationProviders.draft.notifier)
        .removeExercise(widget.workoutKey, widget.exercise.id);
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    if (!removed) {
      messenger.showSnackBar(
        const SnackBar(content: Text(AiGenerationStrings.lastExercise)),
      );
    }
  }

  void _apply() {
    ref
        .read(GenerationProviders.draft.notifier)
        .updateExercise(widget.workoutKey, _exercise);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final working = _exercise.workingSets.toList();
    final first = working.firstOrNull;
    final reps = first == null ? null : GenerationLabels.repRange(first);
    final seconds = first?.durationSeconds;
    final rest = first?.restSeconds;
    const less = AiGenerationStrings.fewer;
    const more = AiGenerationStrings.more;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppSheetPanel(
        title: _exercise.name,
        children: [
          if (first != null) ...[
            GenerationStepper(
              id: 'draft_sets',
              label: AiGenerationStrings.workingSets,
              value: '${working.length}',
              lessLabel: less,
              moreLabel: more,
              onLess: working.length <= 1
                  ? null
                  : () => _change(
                      GeneratedExerciseEdit.setCount(
                        _exercise,
                        working.length - 1,
                      ),
                    ),
              onMore: working.length >= GeneratedExerciseEdit.maxSets
                  ? null
                  : () => _change(
                      GeneratedExerciseEdit.setCount(
                        _exercise,
                        working.length + 1,
                      ),
                    ),
            ),
          ],
          if (reps != null) ...[
            GenerationStepper(
              id: 'draft_reps',
              label: AiGenerationStrings.repsPerSet,
              value: reps,
              lessLabel: less,
              moreLabel: more,
              onLess: () =>
                  _change(GeneratedExerciseEdit.shiftReps(_exercise, -1)),
              onMore: () =>
                  _change(GeneratedExerciseEdit.shiftReps(_exercise, 1)),
            ),
          ] else if (seconds != null) ...[
            GenerationStepper(
              id: 'draft_seconds',
              label: AiGenerationStrings.timePerSet,
              value: AiGenerationStrings.seconds(seconds),
              lessLabel: less,
              moreLabel: more,
              onLess: () => _change(
                GeneratedExerciseEdit.shiftSeconds(
                  _exercise,
                  -GeneratedExerciseEdit.secondsStep,
                ),
              ),
              onMore: () => _change(
                GeneratedExerciseEdit.shiftSeconds(
                  _exercise,
                  GeneratedExerciseEdit.secondsStep,
                ),
              ),
            ),
          ],
          // A superset's rests belong to the group, not to one member.
          if (rest != null && _exercise.superset == null) ...[
            GenerationStepper(
              id: 'draft_rest',
              label: AiGenerationStrings.restField,
              value: AiGenerationStrings.seconds(rest),
              lessLabel: less,
              moreLabel: more,
              onLess: rest <= GeneratedExerciseEdit.minRest
                  ? null
                  : () => _change(
                      GeneratedExerciseEdit.rest(
                        _exercise,
                        rest - GeneratedExerciseEdit.restStep,
                      ),
                    ),
              onMore: () => _change(
                GeneratedExerciseEdit.rest(
                  _exercise,
                  rest + GeneratedExerciseEdit.restStep,
                ),
              ),
            ),
          ],
          if (reps != null) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProgrammeFieldLabel(
                  AiGenerationStrings.weightField,
                  suffix: '· ${widget.units.weightUnit}',
                ),
                AppWhiteSpace.hSm,
                ProgrammeTextField(
                  key: const ValueKey('draft_weight'),
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (text) => _change(
                    GeneratedExerciseEdit.weight(
                      _exercise,
                      WeightFormatter.parse(text, widget.units),
                    ),
                  ),
                ),
              ],
            ),
          ],
          FilledButton(
            key: const ValueKey('draft_apply'),
            style: AppPillButtons.primary(context),
            onPressed: _apply,
            child: const Text(AiGenerationStrings.apply),
          ),
          FilledButton(
            key: const ValueKey('draft_swap'),
            style: AppPillButtons.secondary(context),
            onPressed: _swap,
            child: const Text(AiGenerationStrings.swap),
          ),
          TextButton(
            key: const ValueKey('draft_remove'),
            onPressed: _remove,
            style: TextButton.styleFrom(
              foregroundColor: context.semanticColors.ember,
              minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
              textStyle: AppTextStyles.labelMd,
            ),
            child: const Text(AiGenerationStrings.removeExercise),
          ),
        ],
      ),
    );
  }
}
