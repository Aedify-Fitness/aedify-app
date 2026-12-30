import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/body_measurement_dao.dart';
import 'package:aedify/core/db/daos/exercise_dao.dart';
import 'package:aedify/core/db/daos/set_log_dao.dart';
import 'package:aedify/core/db/daos/strength_anchor_dao.dart';
import 'package:aedify/core/db/daos/workout_session_dao.dart';
import 'package:aedify/core/db/daos/workout_session_exercise_dao.dart';
import 'package:aedify/features/ai_infrastructure/domain/ai_athlete_context.dart';
import 'package:aedify/features/profile/data/profile_repository.dart';
import 'package:aedify/features/profile/domain/profile_view_data.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/profile_strength_lift.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';

abstract interface class AiAthleteContextReader {
  /// Null until the user has a profile.
  Future<AiAthleteContext?> read();
}

/// Formats the profile and the last weeks of training for a prompt.
///
/// Free-form workout and set notes stay on the device: they can hold anything,
/// and the user has not agreed to share them.
class DriftAiAthleteContextReader implements AiAthleteContextReader {
  DriftAiAthleteContextReader({
    required ProfileRepository profiles,
    required AppDatabase database,
    DateTime Function() now = DateTime.now,
  }) : _profiles = profiles,
       _exercises = ExerciseDao(database),
       _sessions = WorkoutSessionDao(database),
       _sessionExercises = WorkoutSessionExerciseDao(database),
       _sets = SetLogDao(database),
       _anchors = StrengthAnchorDao(database),
       _measurements = BodyMeasurementDao(database),
       _now = now;

  static const windowWeeks = 4;

  /// Keeps the log well inside the prompt budget for daily trainers.
  static const maxSessions = 16;
  static const _warmup = 'warmup';

  final ProfileRepository _profiles;
  final ExerciseDao _exercises;
  final WorkoutSessionDao _sessions;
  final WorkoutSessionExerciseDao _sessionExercises;
  final SetLogDao _sets;
  final StrengthAnchorDao _anchors;
  final BodyMeasurementDao _measurements;
  final DateTime Function() _now;

  @override
  Future<AiAthleteContext?> read() async {
    final profile = await _profiles.getProfile();
    if (profile == null) return null;
    final unit = profile.preferredUnits;
    final log = await _readLog(unit);
    return AiAthleteContext(
      experience: profile.experienceLevel,
      goals: profile.goals,
      equipment: profile.equipmentAccess,
      favouriteIds: profile.favoriteExerciseIds.toSet(),
      substitutedIds: profile.substitutedExerciseIds.toSet(),
      injuries: profile.injuriesLimitations,
      recentExerciseIds: log.exerciseIds,
      daysPerWeek: profile.trainingDaysPerWeek,
      hasStrengthBasis:
          log.workingWeights.isNotEmpty ||
          profile.bodyweightKg != null ||
          profile.bench1RmKg != null ||
          profile.squat1RmKg != null ||
          profile.deadlift1RmKg != null,
      values: {
        ...await _profileValues(profile, unit),
        'working_weights.formatted_table': log.workingWeights.isEmpty
            ? null
            : [
                'Exercise | Weight | Reps | Date',
                ...log.workingWeights,
              ].join('\n'),
        'lift_log.window_weeks': '$windowWeeks',
        'lift_log.recent_slice': log.text.isEmpty ? null : log.text,
      },
    );
  }

  Future<Map<String, String?>> _profileValues(
    ProfileViewData profile,
    PreferredUnit unit,
  ) async {
    final anchors = {
      for (final anchor in await _anchors.getAllAnchors()) anchor.id: anchor,
    };
    final measured = [
      for (final item in await _measurements.getMeasurements())
        if (item.bodyweightKg != null) item.measuredAt,
    ]..sort();
    String? anchorDate(ProfileStrengthLift lift) {
      final anchor = anchors[lift.anchorId];
      return anchor == null ? null : _date(anchor.loggedAt ?? anchor.updatedAt);
    }

    final height = profile.heightCm;
    return {
      'profile.name': profile.displayName,
      'profile.sex': profile.sex?.name,
      'profile.dob': _date(profile.dateOfBirth),
      'profile.height': height == null
          ? null
          : '${WeightFormatter.number(unit.toDisplayHeight(height))} '
                '${unit.heightUnit}',
      'profile.bodyweight': _weight(profile.bodyweightKg, unit),
      'profile.bodyweight_date': measured.isEmpty ? null : _date(measured.last),
      'profile.experience_level': profile.experienceLevel.dbValue,
      'profile.goals': _join(profile.goals.map((goal) => goal.dbValue)),
      'profile.training_days': profile.trainingDaysPerWeek?.toString(),
      'profile.training_day_names': _join(
        profile.trainingDays.map((day) => day.name),
      ),
      'profile.session_length_minutes': profile.targetSessionLengthMinutes
          ?.toString(),
      'profile.equipment': _join(
        profile.equipmentAccess.map((item) => item.dbValue),
      ),
      'profile.bench_1rm': _weight(profile.bench1RmKg, unit),
      'profile.bench_1rm_date': anchorDate(ProfileStrengthLift.bench),
      'profile.squat_1rm': _weight(profile.squat1RmKg, unit),
      'profile.squat_1rm_date': anchorDate(ProfileStrengthLift.squat),
      'profile.deadlift_1rm': _weight(profile.deadlift1RmKg, unit),
      'profile.deadlift_1rm_date': anchorDate(ProfileStrengthLift.deadlift),
      'profile.favorites': await _names(profile.favoriteExerciseIds),
      'profile.substitutions': await _names(profile.substitutedExerciseIds),
      'profile.injuries': _join(profile.injuriesLimitations),
      'profile.other_notes': profile.otherNotes,
      'profile.preferred_units': unit.dbValue,
    };
  }

  Future<_TrainingLog> _readLog(PreferredUnit unit) async {
    final from = _now().subtract(const Duration(days: windowWeeks * 7));
    final sessions = [
      for (final session in await _sessions.getCompletedSessions())
        if (session.completedAt?.isAfter(from) ?? false) session,
    ].take(maxSessions);
    final blocks = <String>[];
    final ids = <int>{};
    final working = <int, String>{};
    for (final session in sessions) {
      final duration = session.durationSeconds;
      final lines = [
        '[${_date(session.completedAt)}] — ${session.name}'
            '${duration == null ? '' : ' (duration: ${duration ~/ 60}m)'}',
      ];
      for (final exercise in await _sessionExercises.getBySessionIdOrdered(
        session.id,
      )) {
        final sets = [
          for (final set in await _sets.getBySessionExerciseIdOrdered(
            exercise.id,
          ))
            if (set.completed && !set.skipped) set,
        ];
        if (sets.isEmpty) continue;
        ids.add(exercise.exerciseId);
        lines.addAll(_setLines(exercise.exerciseNameSnapshot, sets, unit));
        final top = _topSet(sets);
        // Sessions run newest first, so the first match is the current weight.
        if (top != null) {
          working.putIfAbsent(
            exercise.exerciseId,
            () =>
                '${exercise.exerciseNameSnapshot} (id ${exercise.exerciseId}) '
                '| ${_weight(top.actualWeightKg, unit)} '
                '| ${top.actualReps ?? '-'} | ${_date(top.performedAt)}',
          );
        }
      }
      if (lines.length == 1) continue;
      final feel = [
        if (session.energyLevel != null) 'energy ${session.energyLevel}/5',
        if (session.perceivedDifficulty != null)
          'difficulty ${session.perceivedDifficulty}/5',
      ];
      if (feel.isNotEmpty) lines.add('Session notes: ${feel.join(', ')}');
      blocks.add([...lines, '---'].join('\n'));
    }
    return _TrainingLog(
      text: blocks.join('\n'),
      exerciseIds: ids,
      workingWeights: working.values.toList(),
    );
  }

  SetLog? _topSet(List<SetLog> sets) {
    SetLog? top;
    for (final set in sets) {
      final weight = set.actualWeightKg ?? 0;
      if (set.setType == _warmup || weight <= 0) continue;
      if (top == null || weight > top.actualWeightKg!) top = set;
    }
    return top;
  }

  /// Equal neighbouring sets share a line: `3 × 8`.
  List<String> _setLines(String name, List<SetLog> sets, PreferredUnit unit) {
    final lines = <String>[];
    var count = 0;
    for (var i = 0; i < sets.length; i++) {
      count++;
      final text = _setText(sets[i], unit);
      if (i + 1 < sets.length && _setText(sets[i + 1], unit) == text) continue;
      lines.add('$name | $count × $text');
      count = 0;
    }
    return lines;
  }

  String _setText(SetLog set, PreferredUnit unit) {
    final seconds = set.actualDurationSeconds;
    final metres = set.actualDistanceMeters;
    final amount = [
      if (set.actualReps != null) '${set.actualReps}',
      if (seconds != null) '${seconds}s',
      if (metres != null) '${WeightFormatter.number(metres)}m',
    ];
    return [
      amount.isEmpty ? '-' : amount.join(' '),
      _weight(set.actualWeightKg, unit) ?? '-',
      set.actualRpe == null ? '-' : WeightFormatter.number(set.actualRpe!),
      '${set.actualRir ?? '-'}',
      set.setType,
    ].join(' | ');
  }

  Future<String?> _names(List<int> ids) async {
    final names = <String>[];
    for (final id in ids) {
      final exercise = await _exercises.getExerciseById(id);
      if (exercise != null) names.add(exercise.name);
    }
    return _join(names);
  }

  String? _weight(double? kilograms, PreferredUnit unit) =>
      kilograms == null ? null : WeightFormatter.label(kilograms, unit);

  String? _join(Iterable<String> values) =>
      values.isEmpty ? null : values.join(', ');

  String? _date(DateTime? value) =>
      value?.toLocal().toIso8601String().substring(0, 10);
}

class _TrainingLog {
  const _TrainingLog({
    required this.text,
    required this.exerciseIds,
    required this.workingWeights,
  });

  final String text;
  final Set<int> exerciseIds;
  final List<String> workingWeights;
}
