import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/programmes/application/programme_builder_state.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/application/programme_builder_controller.dart';
import 'package:aedify/features/programmes/application/programme_exercise_config_adapter.dart';
import 'package:aedify/features/programmes/domain/programme_builder_template_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_week_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_workout_slot_draft.dart';
import 'package:aedify/features/programmes/domain/programme_exercise_draft.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_set_grid.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_sheets.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Edits one programme exercise (sets, rest and notes) with the workout
/// builder's set grid. Reads the live draft so every edit shows at once.
class ProgrammeExerciseSheet extends ConsumerWidget {
  const ProgrammeExerciseSheet({
    super.key,
    required this.provider,
    required this.templateId,
    required this.exerciseId,
  });

  final AsyncNotifierProvider<ProgrammeBuilderController, ProgrammeBuilderState>
  provider;
  final String templateId;
  final String exerciseId;

  static Future<void> show(
    BuildContext context, {
    required AsyncNotifierProvider<
      ProgrammeBuilderController,
      ProgrammeBuilderState
    >
    provider,
    required String templateId,
    required String exerciseId,
  }) => AppSheetPanel.show<void>(
    context,
    ProgrammeExerciseSheet(
      provider: provider,
      templateId: templateId,
      exerciseId: exerciseId,
    ),
  );

  ProgrammeExerciseDraft? _find(ProgrammeBuilderState? state) {
    final templates = <ProgrammeBuilderTemplateDraft>[
      for (final ProgrammeBuilderWeekDraft week
          in state?.draft.weeks ?? const <ProgrammeBuilderWeekDraft>[])
        for (final ProgrammeBuilderWorkoutSlotDraft slot
            in week.slots ?? const <ProgrammeBuilderWorkoutSlotDraft>[])
          if (slot.template?.id == templateId) slot.template!,
    ];
    if (templates.isEmpty) return null;
    return templates.first.exercises
        .where((e) => e.id == exerciseId)
        .firstOrNull;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise = _find(ref.watch(provider).asData?.value);
    if (exercise == null) return const SizedBox.shrink();
    final controller = ref.read(provider.notifier);
    final details = ref
        .watch(
          AppProviders.exerciseDetailControllerProvider(exercise.exerciseId),
        )
        .asData
        ?.value;
    final editor = ProgrammeExerciseConfigAdapter.toEditor(exercise, details);
    final cs = context.colorScheme;

    void update(ProgrammeExerciseDraft next) =>
        controller.updateTemplateExercise(templateId, next);

    Future<void> pickRest() async {
      final rests = exercise.sets.map((s) => s.restSeconds).toSet();
      final picked = await RestPickerSheet.show(
        context,
        title: WorkoutBuilderStrings.restTitle,
        subtitle: WorkoutBuilderStrings.restSubtitle,
        selected: rests.length == 1 ? rests.single : null,
      );
      if (picked == null) return;
      final latest = _find(ref.read(provider).asData?.value);
      if (latest == null) return;
      update(
        latest.copyWith(
          sets: [
            for (final set in latest.sets) set.copyWith(restSeconds: picked),
          ],
        ),
      );
    }

    return AppSheetPanel(
      title: editor.exercise.name,
      subtitle: details?.primaryMuscles.isNotEmpty ?? false
          ? details!.primaryMuscles.join(', ')
          : null,
      children: [
        BuilderSetGrid(
          sets: editor.sets,
          loggingType: ExerciseLoggingType.fromDbWithDefault(
            editor.exercise.loggingType,
          ),
          unit:
              ref.watch(AnalyticsViewProviders.unitsProvider).asData?.value ??
              PreferredUnit.metric,
          onUpdate: (edited) {
            final latest = _find(ref.read(provider).asData?.value);
            if (latest == null) return;
            update(
              latest.copyWith(
                sets: [
                  for (final set in latest.sets)
                    set.id == edited.id
                        ? ProgrammeExerciseConfigAdapter.applyEdit(set, edited)
                        : set,
                ],
              ),
            );
          },
          onArrange: (set, arrangement) => controller.arrangeTemplateSet(
            templateId,
            exercise.id,
            set.id,
            arrangement,
          ),
          onRemove: (set) =>
              controller.removeTemplateSet(templateId, exercise.id, set.id),
          onAdd: () => controller.addTemplateSet(templateId, exercise.id),
          onRest: pickRest,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ProgrammeBuilderStrings.exerciseNotes,
              style: AppTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
            AppWhiteSpace.hSnug,
            TextFormField(
              key: ValueKey('programme_exercise_notes_${exercise.id}'),
              initialValue: exercise.notes,
              minLines: 2,
              maxLines: 4,
              style: AppTextStyles.bodySm.copyWith(color: cs.onSurface),
              decoration: InputDecoration(
                hintText: ProgrammeBuilderStrings.exerciseNotesHint,
                filled: true,
                fillColor: cs.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.controlGap),
                  borderSide: BorderSide(color: context.semanticColors.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.controlGap),
                  borderSide: BorderSide(color: context.semanticColors.line),
                ),
              ),
              onChanged: (value) {
                final latest = _find(ref.read(provider).asData?.value);
                if (latest != null) update(latest.copyWith(notes: value));
              },
            ),
          ],
        ),
        FilledButton(
          key: const ValueKey('programme_exercise_done'),
          style: AppPillButtons.primary(context),
          onPressed: () => context.pop(),
          child: const Text(AppStrings.done),
        ),
        TextButton(
          key: ValueKey('programme_exercise_remove_${exercise.id}'),
          style: TextButton.styleFrom(
            foregroundColor: cs.error,
            minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
          ),
          onPressed: () {
            controller.removeTemplateExercise(templateId, exercise.id);
            context.pop();
          },
          child: const Text(ProgrammeBuilderStrings.removeExercise),
        ),
      ],
    );
  }
}
