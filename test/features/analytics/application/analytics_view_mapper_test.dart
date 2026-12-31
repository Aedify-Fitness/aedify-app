import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/analytics/application/analytics_view_mapper.dart';
import 'package:aedify/features/analytics/domain/analytics_set_log.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/personal_record.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mapper = AnalyticsViewMapper();
  final now = DateTime(2026, 10, 26, 12);
  AnalyticsSetLog log(
    String id, {
    DateTime? time,
    int exerciseId = 1,
    String? session,
    double? weight = 100,
    int? reps = 5,
    ExerciseLoggingType mode = ExerciseLoggingType.repsWeight,
    int? duration,
    bool? deload,
    Set<BodymapBucket> muscles = const {},
  }) => AnalyticsSetLog(
    id: id,
    sessionId: session ?? id,
    sessionExerciseId: 'member-$id',
    exerciseId: exerciseId,
    exerciseName: 'Fixture press',
    sessionName: 'Fixture workout',
    source: SessionSource.standalone,
    performedAt: time ?? now,
    completedAt: now,
    updatedAt: now,
    setIndex: 0,
    modality: mode == ExerciseLoggingType.duration
        ? ExerciseModality.cardio
        : ExerciseModality.strength,
    loggingType: mode,
    actualWeightKg: weight,
    actualReps: reps,
    actualDurationSeconds: duration,
    isDeload: deload,
    muscleGroups: muscles,
  );
  AnalyticsViewData map(
    List<AnalyticsSetLog> logs, {
    AnalyticsRange range = AnalyticsRange.fourWeeks,
    int? id,
  }) => mapper.map(logs, range: range, now: now, exerciseId: id);

  test('empty data has no fabricated volume or trend', () {
    final data = map([]);
    expect(data.sessions, 0);
    expect(data.volumeKgReps, isNull);
    expect(data.weeklyVolume, isEmpty);
    expect(data.hasAnyHistory, isFalse);
  });
  test(
    'counts sessions separately from sets and preserves canonical volume',
    () {
      final data = map([
        log('a', session: 'same'),
        log('b', session: 'same', weight: 50, reps: 10),
      ]);
      expect(data.sessions, 1);
      expect(data.workingSets, 2);
      expect(data.volumeKgReps, 1000);
      expect(data.sessionVolume.single.value, 1000);
      expect(data.exercises.single.name, 'Fixture press');
    },
  );
  test(
    'calendar weeks include quiet weeks without inventing weighted data',
    () {
      final data = map([log('old', time: DateTime(2026, 10, 19)), log('new')]);
      expect(data.weeklyVolume.map((point) => point.value), [0, 0, 500, 500]);
      expect(data.currentWeekVolume, 500);
      expect(data.previousWeekVolume, 500);
      expect(data.weekChangePercent, 0);
    },
  );
  test(
    'reps-only and timed sets count without becoming external volume/e1RM',
    () {
      final data = map([
        log('reps', mode: ExerciseLoggingType.repsOnly, weight: null),
        log(
          'time',
          mode: ExerciseLoggingType.duration,
          weight: null,
          reps: null,
          duration: 60,
        ),
      ]);
      expect(data.sessions, 2);
      expect(data.workingSets, 2);
      expect(data.volumeKgReps, isNull);
      expect(data.strengthTrend, isEmpty);
      expect(data.weeklyVolume, isEmpty);
    },
  );
  test('counts sets per muscle in the visible range', () {
    const both = {BodymapBucket.chest, BodymapBucket.triceps};
    final data = map([
      log('a', muscles: both),
      log('b', muscles: {BodymapBucket.chest}),
      log(
        'old',
        time: now.subtract(const Duration(days: 60)),
        muscles: {BodymapBucket.back},
      ),
    ]);
    expect(data.muscleSets, {BodymapBucket.chest: 2, BodymapBucket.triceps: 1});
  });
  test('display range does not reset personal records', () {
    final data = map([
      log('old', time: now.subtract(const Duration(days: 60)), weight: 120),
      log('new', weight: 100),
    ]);
    expect(data.sessions, 1);
    expect(
      data.records.current
          .singleWhere((record) => record.type == PersonalRecordType.maxWeight)
          .setLogId,
      'old',
    );
    expect(
      data.recentRecords.any(
        (record) => record.type == PersonalRecordType.maxWeight,
      ),
      isFalse,
    );
  });
  test('exercise identity and future-date filtering are retained', () {
    final data = map([
      log('a'),
      log('b', exerciseId: -1),
      log('future', time: now.add(const Duration(days: 1))),
    ], id: -1);
    expect(data.sessions, 1);
    expect(data.exercises.single.id, -1);
  });
  test(
    'strength series chooses session top estimates and excludes high reps',
    () {
      final data = map([
        log('a', session: 'same'),
        log('b', session: 'same', weight: 120),
        log('high', reps: 20),
      ]);
      expect(data.strengthTrend, hasLength(1));
      expect(data.strengthTrend.single.value, closeTo(140, 1e-8));
      expect(data.estimates.estimates, hasLength(3));
    },
  );
  test('invalid actuals and aggregate overflow never enter chart points', () {
    final data = map([
      log('invalid', reps: -1),
      log('a', weight: double.maxFinite, reps: 1),
      log('b', weight: double.maxFinite, reps: 1),
    ]);
    expect(data.workingSets, 2);
    expect(data.volumeKgReps, isNull);
    expect(data.weeklyVolume.every((point) => point.value.isFinite), isTrue);
  });
  test(
    'imperial display converts values without changing stored comparisons',
    () {
      final data = map([log('a', weight: 45.359237)]);
      expect(data.volumeKgReps, closeTo(226.796185, 1e-8));
      expect(
        AnalyticsFormat.weight(45.359237, PreferredUnit.imperial),
        '100.0 lbs',
      );
      expect(
        AnalyticsFormat.weight(
          226.796185,
          PreferredUnit.imperial,
          volume: true,
        ),
        '500 lbs × reps',
      );
      expect(data.records.current.first.value, 45.359237);
    },
  );

  group('Stats v2 derived data', () {
    test(
      'per-exercise strength keeps the best reliable estimate per session',
      () {
        final data = map([
          log('a1', session: 's1', time: DateTime(2026, 10, 12), weight: 100),
          log('a2', session: 's1', time: DateTime(2026, 10, 12), weight: 90),
          log('b1', session: 's2', time: DateTime(2026, 10, 19), weight: 105),
          // Above 10 reps: a low-confidence estimate, never a trend point.
          log('c1', session: 's3', weight: 60, reps: 15),
        ]);
        final exercise = data.exercises.single;
        expect(exercise.strength, hasLength(2));
        expect(
          exercise.strength.first.value,
          closeTo(100 * (1 + 5 / 30), 1e-9),
        );
        expect(exercise.strength.last.value, closeTo(105 * (1 + 5 / 30), 1e-9));
        expect(
          exercise.strengthChange.direction,
          AnalyticsStrengthDirection.rising,
        );
        expect(
          exercise.strengthChange.deltaKg,
          closeTo(5 * (1 + 5 / 30), 1e-9),
        );
      },
    );

    test('session summaries count working sets, volume and new records', () {
      final data = map([
        log('a', session: 'first', time: DateTime(2026, 10, 19), weight: 100),
        log('b', session: 'next', weight: 110),
        log('c', session: 'next', weight: 50, reps: 10),
        log(
          'd',
          session: 'timed',
          mode: ExerciseLoggingType.duration,
          weight: null,
          reps: null,
          duration: 60,
          exerciseId: 2,
        ),
      ]);
      final first = data.sessionSummaries['first']!;
      final next = data.sessionSummaries['next']!;
      expect(first.workingSets, 1);
      expect(first.volumeKg, 500);
      // The first exposure is a baseline, not a record.
      expect(first.hasRecord, isFalse);
      expect(next.workingSets, 2);
      expect(next.volumeKg, 1050);
      expect(next.hasRecord, isTrue);
      expect(data.sessionSummaries['timed']!.volumeKg, isNull);
      // Every new record points back at the set that set it.
      for (final record in data.recentRecords) {
        expect(data.recordSets[record.setLogId], isNotNull);
      }
      expect(data.recordSets['c'], isNull);
    });

    test('best estimated max is the all-time record whatever the range', () {
      final data = map([
        log('old', time: DateTime(2026, 6, 1), weight: 140),
        log('new', weight: 100),
      ]);
      expect(data.workingSets, 1);
      expect(data.bestEstimatedMaxKg[1], closeTo(140 * (1 + 5 / 30), 1e-9));
    });
  });

  test('weeks with deload sets are marked by their week start', () {
    final data = map([
      log('old', time: DateTime(2026, 10, 14), deload: true),
      log('new'),
    ]);
    expect(data.deloadWeeks, {DateTime(2026, 10, 12)});
    expect(
      data.weeklyVolume.map((week) => week.date),
      contains(DateTime(2026, 10, 12)),
    );
  });

  group('AnalyticsStrengthChange', () {
    AnalyticsChartPoint point(int day, double value) =>
        AnalyticsChartPoint(DateTime(2026, 10, day), value);

    test('one point has no direction or delta', () {
      final change = AnalyticsStrengthChange.from([point(1, 100)]);
      expect(change.direction, AnalyticsStrengthDirection.single);
      expect(change.deltaKg, isNull);
    });
    test('a later best is rising', () {
      final change = AnalyticsStrengthChange.from([
        point(1, 100),
        point(8, 98),
        point(15, 104),
      ]);
      expect(change.direction, AnalyticsStrengthDirection.rising);
      expect(change.deltaKg, 4);
    });
    test('below the first point is falling', () {
      final change = AnalyticsStrengthChange.from([
        point(1, 100),
        point(8, 95),
      ]);
      expect(change.direction, AnalyticsStrengthDirection.falling);
      expect(change.deltaKg, -5);
    });
    test('an earlier best held since then is flat, counted in weeks', () {
      final change = AnalyticsStrengthChange.from([
        point(1, 100),
        point(5, 110),
        point(12, 108),
        point(26, 110),
      ]);
      expect(change.direction, AnalyticsStrengthDirection.flat);
      expect(change.flatWeeks, 3);
    });
  });
}
