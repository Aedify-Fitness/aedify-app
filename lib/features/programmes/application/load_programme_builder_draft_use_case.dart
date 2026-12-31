import 'package:aedify/features/programmes/domain/programme_training_block_draft.dart';
import 'package:uuid/uuid.dart';
import 'package:aedify/features/programmes/data/programme_repository.dart';
import 'package:aedify/features/programmes/domain/programme_builder_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_week_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_workout_slot_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_template_draft.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/domain/enum_codec.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:aedify/shared/domain/workout_source.dart';
import 'package:aedify/shared/domain/creation_method.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/core/logging/app_logger.dart';

class LoadProgrammeBuilderDraftUseCase {
  const LoadProgrammeBuilderDraftUseCase({
    required ProgrammeRepository programmeRepository,
  }) : _programmeRepository = programmeRepository;

  static final _logger = AppLogger(name: 'LoadProgrammeBuilderDraftUseCase');

  final ProgrammeRepository _programmeRepository;

  Future<ProgrammeBuilderDraft> createEmptyDraft() async {
    _logger.debug('createEmptyDraft');
    return ProgrammeBuilderDraft(
      id: const Uuid().v4(),
      name: '',
      source: WorkoutSource.manual,
      creationMethod: CreationMethod.manual,
      status: ProgramStatus.inactive,
      weeks: [],
      templates: [],
    );
  }

  Future<ProgrammeBuilderDraft> loadForEdit(String programmeId) async {
    _logger.debug('loadForEdit — id: $programmeId');
    final aggregate = await _programmeRepository.getProgramme(programmeId);
    if (aggregate == null) {
      _logger.error('loadForEdit — programme not found: $programmeId');
      throw Exception(AppErrorStrings.programmeNotFoundWithId(programmeId));
    }

    final program = aggregate.program;

    final templateList = <ProgrammeBuilderTemplateDraft>[];
    for (final t in aggregate.templates) {
      final exercises = await _programmeRepository.getTemplateExercises(t.id);
      templateList.add(
        ProgrammeBuilderTemplateDraft(
          id: t.id,
          templateKey: t.templateKey,
          name: t.name,
          goalTags: EnumCodec.decodeList(t.goalTagsJson, (value) => value),
          dayType: null,
          exercises: exercises,
        ),
      );
    }

    final templateMap = {for (final t in templateList) t.id: t};

    final weeks = aggregate.weeks
        .where(
          (week) =>
              week.weekNumber <= (program.weeksTotal ?? aggregate.weeks.length),
        )
        .map((w) {
          final weekWorkouts =
              aggregate.workouts
                  .where(
                    (wo) => wo.programWeekId == w.id && wo.status != 'removed',
                  )
                  .toList()
                ..sort(
                  (a, b) => _slotIndex(
                    a.occurrenceRef,
                  ).compareTo(_slotIndex(b.occurrenceRef)),
                );

          final slots = weekWorkouts.asMap().entries.map((entry) {
            final idx = entry.key;
            final wo = entry.value;
            return ProgrammeBuilderWorkoutSlotDraft(
              slotIndex: idx,
              scheduledDayIndex: wo.scheduledDayIndex ?? 0,
              name: wo.name,
              scheduledDay: wo.scheduledDayIndex != null
                  ? TrainingDay.values[wo.scheduledDayIndex!]
                  : null,
              template: wo.workoutTemplateId != null
                  ? templateMap[wo.workoutTemplateId]
                  : null,
            );
          }).toList();

          return ProgrammeBuilderWeekDraft(
            id: w.id,
            weekNumber: w.weekNumber,
            slots: slots,
            name: w.notes,
            weekType: WeekType.fromDb(w.weekType),
          );
        })
        .toList();

    return ProgrammeBuilderDraft(
      id: program.id,
      trainingBlocks: [
        for (final block in aggregate.trainingBlocks)
          ProgrammeTrainingBlockDraft(
            id: block.id,
            name: block.name,
            weekCount: block.weekCount,
            focus: TrainingBlockFocus.fromDb(block.focus),
            progressionNotes: block.progressionNotes,
            trainingDays: EnumCodec.decodeSet(
              block.trainingDaysJson,
              TrainingDay.fromDb,
            ),
          ),
      ],
      name: program.name,
      source: WorkoutSource.fromDb(program.source)!,
      creationMethod: CreationMethod.fromDb(program.creationMethod)!,
      status: ProgramStatus.fromDb(program.status),
      description: program.description,
      active: program.active,
      goalTags: EnumCodec.decodeSet(program.goalTagsJson, GoalTag.fromDb),
      equipment: EnumCodec.decodeSet(
        program.equipmentJson,
        EquipmentTag.fromDb,
      ),
      weeks: weeks,
      templates: templateList.map((t) => t.id).toList(),
      weeksTotal: program.weeksTotal,
      daysPerWeek: program.daysPerWeek,
      sessionLengthMinutes: program.sessionLengthMinutes,
    );
  }

  Future<ProgrammeBuilderDraft> loadDuplicate(String programmeId) async {
    final draft = await loadForEdit(programmeId);
    // Saving upserts by id, so a copy that kept the template ids would take
    // the templates away from the original.
    final templates = <String, ProgrammeBuilderTemplateDraft>{};
    ProgrammeBuilderTemplateDraft fresh(ProgrammeBuilderTemplateDraft source) =>
        templates.putIfAbsent(source.id, () => _copyTemplate(source));
    final weeks = [
      for (final week in draft.weeks ?? <ProgrammeBuilderWeekDraft>[])
        week.copyWith(
          id: const Uuid().v4(),
          slots: [
            for (final slot
                in week.slots ?? <ProgrammeBuilderWorkoutSlotDraft>[])
              slot.template == null
                  ? slot
                  : slot.copyWith(template: fresh(slot.template!)),
          ],
        ),
    ];
    return draft.copyWith(
      id: const Uuid().v4(),
      name: '${draft.name} (Copy)',
      trainingBlocks: [
        for (final block in draft.trainingBlocks)
          block.copyWith(id: const Uuid().v4()),
      ],
      weeks: weeks,
      templates: [
        for (final id in draft.templates ?? <String>[])
          templates[id]?.id ?? const Uuid().v4(),
      ],
      source: WorkoutSource.manual,
      creationMethod: CreationMethod.manual,
      status: ProgramStatus.draft,
      active: false,
    );
  }

  static ProgrammeBuilderTemplateDraft _copyTemplate(
    ProgrammeBuilderTemplateDraft source,
  ) {
    const uuid = Uuid();
    final groups = <String, String>{};
    return source.copyWith(
      id: uuid.v4(),
      exercises: [
        for (final exercise in source.exercises)
          exercise.copyWith(
            id: uuid.v4(),
            supersetGroupId: exercise.supersetGroupId == null
                ? null
                : groups.putIfAbsent(exercise.supersetGroupId!, uuid.v4),
            sets: [
              for (final set in exercise.sets) set.copyWith(id: uuid.v4()),
            ],
          ),
      ],
    );
  }

  int _slotIndex(String occurrenceRef) =>
      int.tryParse(occurrenceRef.split('_s').last) ?? 0;
}
