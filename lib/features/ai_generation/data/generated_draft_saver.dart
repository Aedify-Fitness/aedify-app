import 'dart:convert';

import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft_check.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/programme_expander.dart';
import 'package:aedify/features/programmes/data/programme_repository.dart';
import 'package:aedify/features/programmes/domain/ai_programme_metadata.dart';
import 'package:aedify/features/programmes/domain/programme_draft.dart';
import 'package:aedify/features/programmes/domain/programme_exercise_draft.dart';
import 'package:aedify/features/programmes/domain/programme_training_block_draft.dart';
import 'package:aedify/features/programmes/domain/programme_workout_template_draft.dart';
import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/data/saved_workout_repository.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_draft.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_exercise_draft.dart';
import 'package:aedify/shared/domain/creation_method.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:aedify/shared/domain/workout_source.dart';

/// Stores a reviewed draft. Each save checks the draft again, then writes it
/// in one database transaction, so a failure leaves nothing behind.
class GeneratedDraftSaver {
  const GeneratedDraftSaver({
    required SavedWorkoutRepository workouts,
    required ProgrammeRepository programmes,
    required String Function() newId,
    ProgrammeExpander expander = const ProgrammeExpander(),
  }) : _workouts = workouts,
       _programmes = programmes,
       _newId = newId,
       _expander = expander;

  final SavedWorkoutRepository _workouts;
  final ProgrammeRepository _programmes;
  final String Function() _newId;
  final ProgrammeExpander _expander;

  /// Returns the new saved workout's id.
  Future<String> saveWorkout(GeneratedWorkoutDraft draft) {
    GeneratedDraftCheck.ensureSavable(draft);
    return _workouts.saveSavedWorkout(
      SavedWorkoutDraft(
        id: _newId(),
        name: draft.name.trim(),
        source: WorkoutSource.aiGenerated,
        creationMethod: CreationMethod.aiGenerated,
        status: SavedWorkoutStatus.active,
        goalTags: {for (final goal in draft.request.goals) goal.dbValue},
        equipment: draft.request.equipment,
        description: _description(draft),
        estimatedDurationMinutes:
            draft.workout.durationMinutes ?? draft.request.sessionMinutes,
        aiGenerationSnapshotId: draft.provenance.snapshotId,
        aiOutputSchemaVersion: draft.provenance.schemaVersion,
        trainingStyle: draft.trainingStyle?.code,
        exercises: [
          for (final (index, exercise) in draft.workout.exercises.indexed)
            SavedWorkoutExerciseDraft(
              id: _newId(),
              exerciseId: exercise.exerciseId,
              sortOrder: index,
              exerciseRef: exercise.name,
              loggingType: exercise.loggingType,
              exerciseRole: exercise.role,
              supersetGroupId: exercise.superset?.key,
              supersetOrder: _supersetOrder(draft.workout, index),
              restBetweenExercisesSeconds:
                  exercise.superset?.restBetweenSeconds,
              notes: _notes(exercise),
              cuesJson: _cues(exercise),
              sets: _sets(exercise),
            ),
        ],
      ),
    );
  }

  /// Returns the new program's id. [activate] makes it the active program in
  /// the same transaction.
  Future<String> saveProgramme(
    GeneratedProgrammeDraft draft, {
    required bool activate,
  }) {
    GeneratedDraftCheck.ensureSavable(draft);
    final weeks = _expander.expand(draft);
    final templates = <GeneratedWorkout, ProgrammeWorkoutTemplateDraft>{};
    final usedKeys = <String>{};
    for (final week in weeks) {
      for (final day in week.days) {
        if (templates.containsKey(day.workout)) continue;
        var key = day.workout.key;
        while (!usedKeys.add(key)) {
          key = '${key}_w${week.number}';
        }
        templates[day.workout] = _template(
          day.workout,
          key: key,
          sortOrder: templates.length,
        );
      }
    }
    final rules = draft.rules;
    return _programmes.saveProgramme(
      ProgrammeDraft(
        id: _newId(),
        name: draft.name.trim(),
        source: WorkoutSource.aiGenerated,
        creationMethod: CreationMethod.aiGenerated,
        status: activate ? ProgramStatus.active : ProgramStatus.inactive,
        active: activate,
        goalTags: draft.request.goals,
        equipment: draft.request.equipment,
        description: _description(draft),
        weeksTotal: weeks.length,
        daysPerWeek: draft.request.trainingDays.length,
        sessionLengthMinutes: draft.request.sessionMinutes,
        experienceLevelAtCreation: draft.experience,
        preferredUnitsAtCreation: draft.units,
        templates: templates.values.toList(),
        trainingBlocks: _blocks(draft, weeks),
        weekTypes: [for (final week in weeks) week.type],
        weekSlotDayIndices: [
          for (final week in weeks)
            [for (final day in week.days) day.day.index],
        ],
        weekSlotTemplateIds: [
          for (final week in weeks)
            [for (final day in week.days) templates[day.workout]!.id],
        ],
        ai: AiProgrammeMetadata(
          snapshotId: draft.provenance.snapshotId,
          outputSchemaVersion: draft.provenance.schemaVersion,
          periodisationModel: draft.periodisation,
          trainingStyle: draft.trainingStyle?.code,
          referenceStrategy: rules.reference,
          progressionRulesJson: rules.progression,
          deloadRulesJson: rules.deload,
          warmupPolicyJson: rules.warmup,
          fatigueManagementJson: rules.fatigue,
        ),
      ),
    );
  }

  ProgrammeWorkoutTemplateDraft _template(
    GeneratedWorkout workout, {
    required String key,
    required int sortOrder,
  }) {
    // Every copy of a template needs its own superset groups.
    final groups = <String, String>{};
    return ProgrammeWorkoutTemplateDraft(
      id: _newId(),
      templateKey: key,
      name: workout.name,
      goalTags: workout.focusTags,
      sortOrder: sortOrder,
      estimatedDurationMinutes: workout.durationMinutes,
      exercises: [
        for (final (index, exercise) in workout.exercises.indexed)
          ProgrammeExerciseDraft(
            id: _newId(),
            exerciseId: exercise.exerciseId,
            sortOrder: index,
            exerciseRef: exercise.name,
            exerciseRole: exercise.role,
            supersetGroupId: exercise.superset == null
                ? null
                : groups.putIfAbsent(exercise.superset!.key, _newId),
            supersetOrder: _supersetOrder(workout, index),
            restBetweenExercisesSeconds: exercise.superset?.restBetweenSeconds,
            notes: _notes(exercise),
            cuesJson: _cues(exercise),
            sets: _sets(exercise),
          ),
      ],
    );
  }

  /// Neighbouring weeks with the same phase and focus form one block.
  List<ProgrammeTrainingBlockDraft> _blocks(
    GeneratedProgrammeDraft draft,
    List<ExpandedWeek> weeks,
  ) {
    final blocks = <ProgrammeTrainingBlockDraft>[];
    String? phase;
    for (final week in weeks) {
      final focus = _focus(week.type);
      final last = blocks.lastOrNull;
      if (last != null && last.focus == focus && phase == week.phaseName) {
        blocks[blocks.length - 1] = last.copyWith(
          weekCount: last.weekCount + 1,
        );
        continue;
      }
      phase = week.phaseName;
      blocks.add(
        ProgrammeTrainingBlockDraft(
          id: _newId(),
          name: week.phaseName ?? focus.label,
          weekCount: 1,
          focus: focus,
          progressionNotes: week.goal ?? '',
          trainingDays: draft.request.trainingDays,
        ),
      );
    }
    return blocks;
  }

  static TrainingBlockFocus _focus(WeekType type) => switch (type) {
    WeekType.deload => TrainingBlockFocus.deload,
    WeekType.hypertrophy => TrainingBlockFocus.hypertrophyBiased,
    WeekType.strength => TrainingBlockFocus.strengthBiased,
    WeekType.test || WeekType.taper => TrainingBlockFocus.peak,
    WeekType.normal => TrainingBlockFocus.base,
  };

  List<SetPrescriptionDraft> _sets(GeneratedExercise exercise) => [
    for (final (index, set) in exercise.sets.indexed)
      set.copyWith(id: _newId(), setIndex: index),
  ];

  static int? _supersetOrder(GeneratedWorkout workout, int index) {
    final key = workout.exercises[index].superset?.key;
    return key == null
        ? null
        : workout.exercises
              .take(index)
              .where((exercise) => exercise.superset?.key == key)
              .length;
  }

  static String? _description(GeneratedDraft draft) {
    final text = [
      draft.summary.trim(),
      ...draft.notes,
    ].where((line) => line.isNotEmpty).join('\n');
    return text.isEmpty ? null : text;
  }

  static String? _notes(GeneratedExercise exercise) {
    final text = [
      if (exercise.tempo != null) AiGenerationStrings.tempo(exercise.tempo!),
      ...exercise.cues,
      ?exercise.progressionNote,
      ?exercise.substitutionNote,
    ].join('\n');
    return text.isEmpty ? null : text;
  }

  static String? _cues(GeneratedExercise exercise) =>
      exercise.cues.isEmpty ? null : jsonEncode(exercise.cues);
}
