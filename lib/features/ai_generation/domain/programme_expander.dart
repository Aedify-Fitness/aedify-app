import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/load_rounding.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/shared/domain/loading_model.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/domain/week_type.dart';

/// One planned day with the exact weights and sets for its week.
class ExpandedDay {
  const ExpandedDay({required this.day, required this.workout});

  final TrainingDay day;

  /// The same instance is shared by days with identical prescriptions.
  final GeneratedWorkout workout;
}

class ExpandedWeek {
  const ExpandedWeek({
    required this.number,
    required this.type,
    required this.days,
    this.phaseName,
    this.goal,
  });

  final int number;
  final WeekType type;
  final List<ExpandedDay> days;
  final String? phaseName;
  final String? goal;

  ExpandedWeek withDays(List<ExpandedDay> days) => ExpandedWeek(
    number: number,
    type: type,
    days: days,
    phaseName: phaseName,
    goal: goal,
  );
}

/// Works out every week of a template-based plan on the device.
///
/// Weights rise by the plan's weekly step for each earlier building week.
/// Deload weeks are lighter and shorter, and never raise anything. When the
/// model already set weekly load changes itself, only those are used, so a
/// week is not raised twice.
class ProgrammeExpander {
  const ProgrammeExpander();

  static const defaultLoadCut = 20.0;
  static const defaultVolumeCut = 40.0;
  static const defaultDeloadRpe = 6.0;

  /// Weekly steps for beginners (PRD FR-3.5.3).
  static const beginnerUpperKg = 1.0;
  static const beginnerLowerKg = 2.5;

  List<ExpandedWeek> expand(GeneratedProgrammeDraft draft) {
    final days = draft.request.sortedDays;
    final templates = {for (final item in draft.templates) item.key: item};
    final cache = <String, GeneratedWorkout>{};
    final weeks = <ExpandedWeek>[];
    final hasOwnLoads = draft.weeks.any(
      (week) =>
          !week.isDeload && week.days.any((day) => (day.loadPercent ?? 0) != 0),
    );
    final limiter = draft.isBeginner ? _BeginnerLimiter() : null;
    var buildingWeeks = 0;
    for (final week in draft.weeks) {
      final steps = hasOwnLoads ? 0 : buildingWeeks;
      final expanded = ExpandedWeek(
        number: week.number,
        type: week.type,
        phaseName: week.phaseName,
        goal: week.goal,
        days: [
          for (var i = 0; i < week.days.length && i < days.length; i++)
            ExpandedDay(
              day: days[i],
              workout:
                  _override(draft, week, week.days[i]) ??
                  _cached(
                    cache,
                    draft,
                    week,
                    week.days[i],
                    templates[week.days[i].workoutKey]!,
                    steps,
                  ),
            ),
        ],
      );
      weeks.add(limiter?.limit(expanded, buildingWeeks) ?? expanded);
      if (!week.isDeload) buildingWeeks++;
    }
    return weeks;
  }

  GeneratedWorkout? _override(
    GeneratedProgrammeDraft draft,
    GeneratedWeek week,
    GeneratedDay day,
  ) => draft.overrides
      .where(
        (item) =>
            item.weekNumber == week.number && item.dayIndex == day.dayIndex,
      )
      .firstOrNull
      ?.workout;

  GeneratedWorkout _cached(
    Map<String, GeneratedWorkout> cache,
    GeneratedProgrammeDraft draft,
    GeneratedWeek week,
    GeneratedDay day,
    GeneratedWorkout template,
    int steps,
  ) {
    final change = week.isDeload
        ? _WeekChange(
            loadPercent:
                -(_cut(day.loadPercent) ??
                    draft.deload.loadReductionPercent ??
                    defaultLoadCut),
            volumePercent:
                -(_cut(day.volumePercent) ??
                    draft.deload.volumeReductionPercent ??
                    defaultVolumeCut),
            rpeCap: day.rpeCap ?? draft.deload.rpeCap ?? defaultDeloadRpe,
            steps: 0,
          )
        : _WeekChange(
            loadPercent: day.loadPercent ?? 0,
            volumePercent: day.volumePercent ?? 0,
            rpeCap: day.rpeCap,
            // Weeks that raise nothing share one workout.
            steps:
                template.exercises.any(
                  (item) => _stepKg(draft, template.key, item) > 0,
                )
                ? steps
                : 0,
          );
    return cache.putIfAbsent(
      '${template.key}|$change',
      () => template.copyWith(
        exercises: [
          for (final exercise in template.exercises)
            _exercise(exercise, change, _stepKg(draft, template.key, exercise)),
        ],
      ),
    );
  }

  /// A deload never adds work, whatever sign the model used.
  static double? _cut(double? percent) =>
      percent == null || percent == 0 ? null : percent.abs();

  /// Weekly increase for [exercise], or 0 when it does not rise by weight.
  double _stepKg(
    GeneratedProgrammeDraft draft,
    String workoutKey,
    GeneratedExercise exercise,
  ) {
    if (!exercise.block.isTraining ||
        exercise.workingSets.any(
          (set) => set.loadingModel == LoadingModel.doubleProgression,
        )) {
      return 0;
    }
    final limit = exercise.isLowerBody ? beginnerLowerKg : beginnerUpperKg;
    double increment(GeneratedProgressionRule rule) =>
        exercise.isLowerBody ? rule.lowerIncrementKg : rule.upperIncrementKg;
    final isMain = exercise.block == GeneratedBlock.main;
    final step = draft.progression
        .where(
          (rule) =>
              rule.appliesTo(workoutKey, exercise.exerciseId) &&
              (isMain || rule.exerciseIds.isNotEmpty) &&
              rule.type != LoadingModel.doubleProgression.dbValue,
        )
        .map(increment)
        .where((value) => value > 0)
        .firstOrNull;
    if (!draft.isBeginner) return step ?? 0;
    if (step != null) return step < limit ? step : limit;
    // The linear beginner plan always rises, even if its rule left it out.
    return isMain && draft.request.beginnerPath == BeginnerPath.a ? limit : 0;
  }

  GeneratedExercise _exercise(
    GeneratedExercise exercise,
    _WeekChange change,
    double stepKg,
  ) {
    if (!exercise.block.isTraining) return exercise;
    final base = _heaviest(exercise.workingSets);
    final working = [
      for (final set in exercise.workingSets) _workingSet(set, change, stepKg),
    ];
    final kept = _resize(working, change.volumePercent);
    final top = _heaviest(kept);
    final ratio = base == null || top == null || base == 0 ? 1.0 : top / base;
    final warmups = [
      for (final set in exercise.sets)
        if (set.setType == SetType.warmup)
          switch (set.prescribedWeightKg) {
            final kilograms? when ratio != 1 => set.copyWith(
              prescribedWeightKg: LoadRounding.down(kilograms * ratio),
            ),
            _ => set,
          },
    ];
    final sets = [...warmups, ...kept];
    return exercise.copyWith(
      sets: [
        for (var i = 0; i < sets.length; i++) sets[i].copyWith(setIndex: i),
      ],
    );
  }

  static double? _heaviest(Iterable<SetPrescriptionDraft> sets) {
    final loads = sets.map((set) => set.prescribedWeightKg ?? 0);
    final top = loads.fold<double>(0, (a, b) => a > b ? a : b);
    return top == 0 ? null : top;
  }

  SetPrescriptionDraft _workingSet(
    SetPrescriptionDraft set,
    _WeekChange change,
    double stepKg,
  ) {
    final kilograms = set.prescribedWeightKg;
    final fraction = set.prescribedWeightPct1rm;
    final factor = 1 + change.loadPercent / 100;
    // Percentages of a max follow the plan's own weekly changes only.
    final step = fraction == null ? stepKg * change.steps : 0;
    final raised = kilograms == null || kilograms == 0
        ? kilograms
        : LoadRounding.nearest((kilograms + step) * factor);
    final cap = change.rpeCap;
    double? capped(double? rpe) =>
        rpe == null || cap == null || rpe <= cap ? rpe : cap;
    return set.copyWith(
      prescribedWeightKg: raised,
      prescribedWeightPct1rm: fraction == null ? null : fraction * factor,
      loadSelectionNote: factor != 1 && fraction != null
          ? null
          : set.loadSelectionNote,
      prescribedRpeMin: capped(set.prescribedRpeMin),
      prescribedRpeMax: capped(set.prescribedRpeMax) ?? cap,
      prescribedRir: cap != null && set.prescribedRir != null
          ? _atLeast(set.prescribedRir!, (10 - cap).floor())
          : set.prescribedRir,
    );
  }

  static int _atLeast(int value, int minimum) =>
      value < minimum ? minimum : value;

  /// Drops sets from the end, or repeats the last one. Keeps at least one.
  List<SetPrescriptionDraft> _resize(
    List<SetPrescriptionDraft> sets,
    double percent,
  ) {
    if (percent == 0 || sets.isEmpty) return sets;
    final count = (sets.length * (1 + percent / 100)).round().clamp(
      1,
      sets.length * 2,
    );
    return [
      for (var i = 0; i < count; i++) i < sets.length ? sets[i] : sets.last,
    ];
  }
}

class _WeekChange {
  const _WeekChange({
    required this.loadPercent,
    required this.volumePercent,
    required this.rpeCap,
    required this.steps,
  });

  final double loadPercent;
  final double volumePercent;
  final double? rpeCap;
  final int steps;

  @override
  String toString() => '$loadPercent/$volumePercent/$rpeCap/$steps';
}

/// Holds a beginner's weights to the weekly limit, however the plan raised
/// them: a weekly change, another workout or a day written out in full.
class _BeginnerLimiter {
  /// Weekly rise for a percentage whose max is unknown.
  static const _fractionStep = 0.025;

  /// Heaviest working weight of each exercise so far, and the last building
  /// week it was trained in. A lighter week does not lower it.
  final _last = <int, _LastLoad>{};

  ExpandedWeek limit(ExpandedWeek week, int buildingWeek) {
    // Days that share a workout keep sharing it.
    final limited = Map<GeneratedWorkout, GeneratedWorkout>.identity();
    final days = [
      for (final day in week.days)
        ExpandedDay(
          day: day.day,
          workout: limited.putIfAbsent(
            day.workout,
            () => _workout(day.workout, buildingWeek),
          ),
        ),
    ];
    if (week.type != WeekType.deload) _remember(limited.values, buildingWeek);
    return week.withDays(days);
  }

  void _remember(Iterable<GeneratedWorkout> workouts, int buildingWeek) {
    final tops = <int, _LastLoad>{};
    for (final exercise in workouts.expand((item) => item.exercises)) {
      final before = tops[exercise.exerciseId] ?? _last[exercise.exerciseId];
      final kilograms = ProgrammeExpander._heaviest(exercise.workingSets);
      final fraction = _heaviestFraction(exercise);
      if (kilograms == null && fraction == null) continue;
      tops[exercise.exerciseId] = _LastLoad(
        week: buildingWeek,
        kilograms: _higher(before?.kilograms, kilograms),
        fraction: _higher(before?.fraction, fraction),
      );
    }
    _last.addAll(tops);
  }

  GeneratedWorkout _workout(GeneratedWorkout workout, int buildingWeek) {
    var isChanged = false;
    final exercises = [
      for (final exercise in workout.exercises)
        () {
          final scale = _scale(exercise, buildingWeek);
          if (scale >= 1) return exercise;
          isChanged = true;
          return _scaled(exercise, scale);
        }(),
    ];
    return isChanged ? workout.copyWith(exercises: exercises) : workout;
  }

  double _scale(GeneratedExercise exercise, int buildingWeek) {
    final last = _last[exercise.exerciseId];
    if (last == null) return 1;
    final weeks = buildingWeek - last.week;
    final step = exercise.isLowerBody
        ? ProgrammeExpander.beginnerLowerKg
        : ProgrammeExpander.beginnerUpperKg;
    final kilograms = ProgrammeExpander._heaviest(exercise.workingSets);
    if (kilograms != null && last.kilograms != null) {
      return (last.kilograms! + step * weeks) / kilograms;
    }
    final fraction = _heaviestFraction(exercise);
    return fraction == null || last.fraction == null
        ? 1
        : (last.fraction! + _fractionStep * weeks) / fraction;
  }

  /// Rounds down, so rounding never passes the limit.
  static GeneratedExercise _scaled(GeneratedExercise exercise, double scale) =>
      exercise.copyWith(
        sets: [
          for (final set in exercise.sets)
            set.copyWith(
              prescribedWeightKg: set.prescribedWeightKg == null
                  ? null
                  : LoadRounding.down(set.prescribedWeightKg! * scale),
              prescribedWeightPct1rm: set.prescribedWeightPct1rm == null
                  ? null
                  : set.prescribedWeightPct1rm! * scale,
              loadSelectionNote: set.prescribedWeightPct1rm == null
                  ? set.loadSelectionNote
                  : null,
            ),
        ],
      );

  static double? _heaviestFraction(GeneratedExercise exercise) => exercise
      .workingSets
      .map((set) => set.prescribedWeightPct1rm)
      .fold(null, _higher);

  static double? _higher(double? a, double? b) =>
      a == null || (b != null && b > a) ? b : a;
}

class _LastLoad {
  const _LastLoad({required this.week, this.kilograms, this.fraction});

  final int week;
  final double? kilograms;
  final double? fraction;
}
