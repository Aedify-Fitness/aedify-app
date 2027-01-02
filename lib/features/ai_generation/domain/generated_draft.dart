import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/shared/domain/exercise_role.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/week_type.dart';

/// Which kind of training a strength + hypertrophy draft follows.
enum GeneratedTrainingStyle {
  strengthHypertrophy('strength_hypertrophy'),
  powerbuilding('powerbuilding');

  const GeneratedTrainingStyle(this.code);

  final String code;

  static GeneratedTrainingStyle? fromCode(Object? value) =>
      values.where((style) => style.code == value).firstOrNull;
}

/// Facts about the run behind a draft. Never holds a prompt or a raw answer.
class GenerationProvenance {
  const GenerationProvenance({
    required this.schemaVersion,
    required this.providerLabel,
    required this.modelLabel,
    this.snapshotId,
    this.wasRepaired = false,
    this.warningCodes = const [],
    this.referenceFiles = const [],
    this.sourceNote,
  });

  final int schemaVersion;
  final String providerLabel;
  final String modelLabel;
  final String? snapshotId;
  final bool wasRepaired;

  /// Codes of checks that passed with a remark.
  final List<String> warningCodes;
  final List<String> referenceFiles;
  final String? sourceNote;
}

/// One workout: a day's session, or a program template.
class GeneratedWorkout {
  const GeneratedWorkout({
    required this.key,
    required this.name,
    required this.exercises,
    this.focusTags = const [],
    this.durationMinutes,
  });

  final String key;
  final String name;
  final List<GeneratedExercise> exercises;
  final List<String> focusTags;
  final int? durationMinutes;

  GeneratedWorkout copyWith({
    String? name,
    List<GeneratedExercise>? exercises,
  }) => GeneratedWorkout(
    key: key,
    name: name ?? this.name,
    exercises: exercises ?? this.exercises,
    focusTags: focusTags,
    durationMinutes: durationMinutes,
  );
}

/// A checked answer on the review screen. In memory only until it is saved.
sealed class GeneratedDraft {
  const GeneratedDraft({
    required this.name,
    required this.summary,
    required this.request,
    required this.provenance,
    required this.experience,
    required this.units,
    this.trainingStyle,
    this.notes = const [],
  });

  final String name;
  final String summary;
  final GenerationRequest request;
  final GenerationProvenance provenance;
  final ExperienceLevel experience;
  final PreferredUnit units;
  final GeneratedTrainingStyle? trainingStyle;
  final List<String> notes;

  List<GeneratedWorkout> get workouts;

  bool get isBeginner =>
      experience == ExperienceLevel.novice ||
      experience == ExperienceLevel.beginner;

  /// Whether any load is an estimate to be tested in the gym.
  bool get hasCalibration => workouts.any(
    (workout) => workout.exercises.any(
      (exercise) => exercise.sets.any((set) => set.isCalibrationEstimate),
    ),
  );

  GeneratedDraft renamed(String name);

  /// Replaces the workout with the same key.
  GeneratedDraft withWorkout(GeneratedWorkout workout);

  /// Names only, for a follow-up request.
  String get outline => [
    for (final workout in workouts)
      '${workout.name}: '
          '${workout.exercises.map((exercise) => exercise.name).join(', ')}',
  ].join('\n');
}

class GeneratedWorkoutDraft extends GeneratedDraft {
  const GeneratedWorkoutDraft({
    required super.name,
    required super.summary,
    required super.request,
    required super.provenance,
    required super.experience,
    required super.units,
    required this.workout,
    this.intent,
    super.trainingStyle,
    super.notes,
  });

  final GeneratedWorkout workout;
  final String? intent;

  @override
  List<GeneratedWorkout> get workouts => [workout];

  @override
  GeneratedWorkoutDraft renamed(String name) => _copy(name: name);

  @override
  GeneratedWorkoutDraft withWorkout(GeneratedWorkout workout) =>
      _copy(workout: workout);

  GeneratedWorkoutDraft _copy({String? name, GeneratedWorkout? workout}) =>
      GeneratedWorkoutDraft(
        name: name ?? this.name,
        summary: summary,
        request: request,
        provenance: provenance,
        experience: experience,
        units: units,
        workout: workout ?? this.workout,
        intent: intent,
        trainingStyle: trainingStyle,
        notes: notes,
      );
}

/// How one scheduled day differs from its template.
class GeneratedDay {
  const GeneratedDay({
    required this.dayIndex,
    required this.workoutKey,
    this.loadPercent,
    this.volumePercent,
    this.rpeCap,
    this.note,
  });

  /// The model's own numbering inside the week.
  final int dayIndex;
  final String workoutKey;
  final double? loadPercent;
  final double? volumePercent;
  final double? rpeCap;
  final String? note;
}

class GeneratedWeek {
  const GeneratedWeek({
    required this.number,
    required this.type,
    required this.days,
    this.phaseName,
    this.goal,
  });

  final int number;
  final WeekType type;
  final List<GeneratedDay> days;
  final String? phaseName;
  final String? goal;

  bool get isDeload => type == WeekType.deload;
}

class GeneratedProgressionRule {
  const GeneratedProgressionRule({
    this.workoutKeys = const {},
    this.exerciseIds = const {},
    this.type,
    this.condition,
    this.upperIncrementKg = 0,
    this.lowerIncrementKg = 0,
    this.accessoryAction,
    this.stallNote,
  });

  /// Empty means every workout.
  final Set<String> workoutKeys;

  /// Empty means every exercise.
  final Set<int> exerciseIds;
  final String? type;
  final String? condition;
  final double upperIncrementKg;
  final double lowerIncrementKg;
  final String? accessoryAction;
  final String? stallNote;

  bool appliesTo(String workoutKey, int exerciseId) =>
      (workoutKeys.isEmpty || workoutKeys.contains(workoutKey)) &&
      (exerciseIds.isEmpty || exerciseIds.contains(exerciseId));
}

class GeneratedDeloadRules {
  const GeneratedDeloadRules({
    this.volumeReductionPercent,
    this.loadReductionPercent,
    this.rpeCap,
    this.note,
  });

  final double? volumeReductionPercent;
  final double? loadReductionPercent;
  final double? rpeCap;
  final String? note;
}

/// A day the model wrote out in full instead of using its template.
class GeneratedOverride {
  const GeneratedOverride({
    required this.weekNumber,
    required this.dayIndex,
    required this.workout,
    this.reason,
  });

  final int weekNumber;
  final int dayIndex;
  final GeneratedWorkout workout;
  final String? reason;

  GeneratedOverride withWorkout(GeneratedWorkout workout) => GeneratedOverride(
    weekNumber: weekNumber,
    dayIndex: dayIndex,
    workout: workout,
    reason: reason,
  );
}

/// The rule blocks as the model wrote them, kept with the saved program.
class GeneratedRuleJson {
  const GeneratedRuleJson({
    this.progression,
    this.deload,
    this.warmup,
    this.fatigue,
    this.reference,
  });

  final String? progression;
  final String? deload;
  final String? warmup;
  final String? fatigue;
  final String? reference;
}

class GeneratedProgrammeDraft extends GeneratedDraft {
  const GeneratedProgrammeDraft({
    required super.name,
    required super.summary,
    required super.request,
    required super.provenance,
    required super.experience,
    required super.units,
    required this.templates,
    required this.weeks,
    this.progression = const [],
    this.deload = const GeneratedDeloadRules(),
    this.overrides = const [],
    this.periodisation,
    this.guidance,
    this.rules = const GeneratedRuleJson(),
    super.trainingStyle,
    super.notes,
  });

  final List<GeneratedWorkout> templates;
  final List<GeneratedWeek> weeks;
  final List<GeneratedProgressionRule> progression;
  final GeneratedDeloadRules deload;
  final List<GeneratedOverride> overrides;
  final String? periodisation;
  final String? guidance;
  final GeneratedRuleJson rules;

  /// Overrides come last, so every exercise in the plan can be reviewed.
  @override
  List<GeneratedWorkout> get workouts => [
    ...templates,
    for (final override in overrides) override.workout,
  ];

  List<int> get deloadWeeks => [
    for (final week in weeks)
      if (week.isDeload) week.number,
  ];

  @override
  GeneratedProgrammeDraft renamed(String name) => _copy(name: name);

  @override
  GeneratedProgrammeDraft withWorkout(GeneratedWorkout workout) => _copy(
    templates: [
      for (final item in templates) item.key == workout.key ? workout : item,
    ],
    overrides: [
      for (final item in overrides)
        item.workout.key == workout.key ? item.withWorkout(workout) : item,
    ],
  );

  GeneratedProgrammeDraft _copy({
    String? name,
    List<GeneratedWorkout>? templates,
    List<GeneratedOverride>? overrides,
  }) => GeneratedProgrammeDraft(
    name: name ?? this.name,
    summary: summary,
    request: request,
    provenance: provenance,
    experience: experience,
    units: units,
    templates: templates ?? this.templates,
    weeks: weeks,
    progression: progression,
    deload: deload,
    overrides: overrides ?? this.overrides,
    periodisation: periodisation,
    guidance: guidance,
    rules: rules,
    trainingStyle: trainingStyle,
    notes: notes,
  );
}

/// Labels shown for strength + hypertrophy drafts.
extension GeneratedRoles on GeneratedDraft {
  bool get showsRoles =>
      trainingStyle != null &&
      workouts.any(
        (workout) => workout.exercises.any(
          (exercise) =>
              exercise.role != null && exercise.role != ExerciseRole.tertiary,
        ),
      );
}
