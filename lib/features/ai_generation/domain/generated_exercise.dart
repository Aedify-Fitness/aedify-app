import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/shared/domain/exercise_role.dart';
import 'package:aedify/shared/domain/set_type.dart';

/// Where an exercise sits in a workout.
enum GeneratedBlock {
  warmup,
  main,
  accessory,
  conditioning,
  cooldown,
  mobility,
  recovery;

  static GeneratedBlock fromCode(Object? value) => values.firstWhere(
    (block) => block.name == value,
    orElse: () => GeneratedBlock.main,
  );

  /// Main and accessory work: the part that progresses and must have
  /// working sets.
  bool get isTraining =>
      this == GeneratedBlock.main || this == GeneratedBlock.accessory;
}

/// Exercises done back to back. Shared by every member.
class GeneratedSuperset {
  const GeneratedSuperset({
    required this.key,
    required this.label,
    this.restBetweenSeconds,
    this.restAfterSeconds,
  });

  final String key;
  final String label;
  final int? restBetweenSeconds;
  final int? restAfterSeconds;
}

/// One exercise of an unsaved draft. Weights are kilograms.
class GeneratedExercise {
  const GeneratedExercise({
    required this.id,
    required this.exerciseId,
    required this.name,
    required this.block,
    required this.sets,
    this.role,
    this.loggingType,
    this.isLowerBody = false,
    this.superset,
    this.tempo,
    this.cues = const [],
    this.substitutionNote,
    this.progressionNote,
  });

  final String id;
  final int exerciseId;
  final String name;
  final GeneratedBlock block;
  final List<SetPrescriptionDraft> sets;
  final ExerciseRole? role;
  final String? loggingType;
  final bool isLowerBody;
  final GeneratedSuperset? superset;
  final String? tempo;
  final List<String> cues;
  final String? substitutionNote;
  final String? progressionNote;

  Iterable<SetPrescriptionDraft> get workingSets =>
      sets.where((set) => set.setType == SetType.working);

  static const _unchanged = Object();

  GeneratedExercise copyWith({
    String? id,
    int? exerciseId,
    String? name,
    List<SetPrescriptionDraft>? sets,
    bool? isLowerBody,
    Object? loggingType = _unchanged,
    Object? superset = _unchanged,
    Object? tempo = _unchanged,
    List<String>? cues,
    Object? substitutionNote = _unchanged,
    Object? progressionNote = _unchanged,
  }) => GeneratedExercise(
    id: id ?? this.id,
    exerciseId: exerciseId ?? this.exerciseId,
    name: name ?? this.name,
    block: block,
    sets: sets ?? this.sets,
    role: role,
    loggingType: identical(loggingType, _unchanged)
        ? this.loggingType
        : loggingType as String?,
    isLowerBody: isLowerBody ?? this.isLowerBody,
    superset: identical(superset, _unchanged)
        ? this.superset
        : superset as GeneratedSuperset?,
    tempo: identical(tempo, _unchanged) ? this.tempo : tempo as String?,
    cues: cues ?? this.cues,
    substitutionNote: identical(substitutionNote, _unchanged)
        ? this.substitutionNote
        : substitutionNote as String?,
    progressionNote: identical(progressionNote, _unchanged)
        ? this.progressionNote
        : progressionNote as String?,
  );
}
