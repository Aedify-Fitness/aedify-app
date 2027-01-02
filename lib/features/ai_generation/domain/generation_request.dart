import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/training_day.dart';

enum GenerationScope { today, programme }

/// How a beginner's first program is built.
enum BeginnerPath {
  /// The classic linear plan with fixed weekly steps.
  a(AiOperationId.programmeBeginnerPathA),

  /// A plan shaped around the user's own answers.
  b(AiOperationId.programmeBeginnerPathB);

  const BeginnerPath(this.operation);

  final AiOperationId operation;
}

enum PeriodisationModel {
  linear,
  block,
  undulating;

  static PeriodisationModel? fromDb(String? value) =>
      values.where((model) => model.name == value).firstOrNull;
}

/// The part of the body a single workout trains.
enum WorkoutSplit {
  fullBody('full body', {}),
  upper('upper body', {
    BodymapBucket.chest,
    BodymapBucket.back,
    BodymapBucket.shoulders,
    BodymapBucket.biceps,
    BodymapBucket.triceps,
  }),
  lower('lower body', {
    BodymapBucket.quads,
    BodymapBucket.hamstrings,
    BodymapBucket.glutes,
    BodymapBucket.calves,
  }),
  push('push', {
    BodymapBucket.chest,
    BodymapBucket.shoulders,
    BodymapBucket.triceps,
  }),
  pull('pull', {
    BodymapBucket.back,
    BodymapBucket.biceps,
    BodymapBucket.forearms,
  }),
  legs('legs', {
    BodymapBucket.quads,
    BodymapBucket.hamstrings,
    BodymapBucket.glutes,
    BodymapBucket.calves,
    BodymapBucket.adductors,
  });

  const WorkoutSplit(this.prompt, this.muscles);

  /// Wording sent to the model.
  final String prompt;
  final Set<BodymapBucket> muscles;
}

/// What still has to be fixed before a request can be sent.
enum GenerationGap { goals, trainingDays, equipment, strengthBasis }

/// Everything the user chose on the generator form.
class GenerationRequest {
  const GenerationRequest({
    this.scope = GenerationScope.today,
    this.goals = const {},
    this.trainingDays = const {},
    this.weeks = defaultWeeks,
    this.sessionMinutes = 60,
    this.equipment = const {},
    this.split = WorkoutSplit.fullBody,
    this.muscles = const {},
    this.intent = '',
    this.note = '',
    this.includeWarmup = true,
    this.includeCooldown = false,
    this.periodisation,
    this.beginnerPath,
    this.replacesTodaysWorkout,
    this.feedback,
  });

  static const minWeeks = 8;
  static const maxWeeks = 16;
  static const defaultWeeks = 12;
  static const sessionLengths = [30, 45, 60, 75, 90, 120];
  static const maxNoteLength = 500;
  static const maxNameLength = 80;

  final GenerationScope scope;
  final Set<GoalTag> goals;
  final Set<TrainingDay> trainingDays;
  final int weeks;
  final int sessionMinutes;
  final Set<EquipmentTag> equipment;
  final WorkoutSplit split;

  /// Specific muscles. When set, they replace [split].
  final Set<BodymapBucket> muscles;
  final String intent;
  final String note;
  final bool includeWarmup;
  final bool includeCooldown;
  final PeriodisationModel? periodisation;

  /// Set only for beginners' programs.
  final BeginnerPath? beginnerPath;

  /// Name of the scheduled workout this one stands in for.
  final String? replacesTodaysWorkout;

  /// What to change compared with an earlier draft.
  final GenerationFeedback? feedback;

  bool get isProgramme => scope == GenerationScope.programme;

  AiOperationId get operation => !isProgramme
      ? AiOperationId.dailyWorkout
      : beginnerPath?.operation ?? AiOperationId.programmeGeneral;

  List<TrainingDay> get sortedDays =>
      trainingDays.toList()..sort((a, b) => a.index.compareTo(b.index));

  /// [hasStrengthBasis] is whether loads can be estimated for strength work.
  Set<GenerationGap> gaps({required bool hasStrengthBasis}) => {
    if (goals.isEmpty) GenerationGap.goals,
    if (isProgramme && trainingDays.isEmpty) GenerationGap.trainingDays,
    if (equipment.isEmpty) GenerationGap.equipment,
    if (goals.contains(GoalTag.increaseStrength) && !hasStrengthBasis)
      GenerationGap.strengthBasis,
  };

  static const _unchanged = Object();

  GenerationRequest copyWith({
    GenerationScope? scope,
    Set<GoalTag>? goals,
    Set<TrainingDay>? trainingDays,
    int? weeks,
    int? sessionMinutes,
    Set<EquipmentTag>? equipment,
    WorkoutSplit? split,
    Set<BodymapBucket>? muscles,
    String? intent,
    String? note,
    bool? includeWarmup,
    bool? includeCooldown,
    Object? periodisation = _unchanged,
    Object? beginnerPath = _unchanged,
    Object? feedback = _unchanged,
  }) => GenerationRequest(
    scope: scope ?? this.scope,
    goals: goals ?? this.goals,
    trainingDays: trainingDays ?? this.trainingDays,
    weeks: weeks ?? this.weeks,
    sessionMinutes: sessionMinutes ?? this.sessionMinutes,
    equipment: equipment ?? this.equipment,
    split: split ?? this.split,
    muscles: muscles ?? this.muscles,
    intent: intent ?? this.intent,
    note: note ?? this.note,
    includeWarmup: includeWarmup ?? this.includeWarmup,
    includeCooldown: includeCooldown ?? this.includeCooldown,
    periodisation: identical(periodisation, _unchanged)
        ? this.periodisation
        : periodisation as PeriodisationModel?,
    beginnerPath: identical(beginnerPath, _unchanged)
        ? this.beginnerPath
        : beginnerPath as BeginnerPath?,
    replacesTodaysWorkout: replacesTodaysWorkout,
    feedback: identical(feedback, _unchanged)
        ? this.feedback
        : feedback as GenerationFeedback?,
  );
}

/// A wish for the next draft, with a short outline of the last one.
class GenerationFeedback {
  const GenerationFeedback({required this.text, required this.previousOutline});

  final String text;

  /// Workout and exercise names only.
  final String previousOutline;
}
