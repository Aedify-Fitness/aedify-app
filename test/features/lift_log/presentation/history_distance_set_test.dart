import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/set_log_dao.dart';
import 'package:aedify/core/db/daos/workout_session_dao.dart';
import 'package:aedify/core/db/daos/workout_session_exercise_dao.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/lift_log/data/drift_workout_history_repository.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/lift_log/presentation/widgets/workout_history_set_row.dart';
import 'package:aedify/features/lift_log/presentation/workout_history_detail_screen.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('history format', () {
    WorkoutHistorySetItem item({double? metres, int? seconds}) =>
        WorkoutHistorySetItem(
          id: 'd',
          setIndex: 0,
          setType: SetType.working,
          completed: true,
          skipped: false,
          actualDistanceMeters: metres,
          actualDurationSeconds: seconds,
          prescribedDistanceMeters: 2000,
          loggingType: ExerciseLoggingType.distance,
        );

    test('distance leads, then time and pace', () {
      expect(
        WorkoutHistoryFormat.actual(
          item(metres: 2000, seconds: 480),
          PreferredUnit.metric,
        ),
        '2 km · 480 s · 4:00 /km',
      );
      expect(
        WorkoutHistoryFormat.actual(item(metres: 400), PreferredUnit.metric),
        '400 m',
      );
      expect(
        WorkoutHistoryFormat.planned(item(metres: 400), PreferredUnit.metric),
        WorkoutHistoryStrings.planned('2 km'),
      );
    });

    test('imperial users read yards and miles', () {
      expect(
        WorkoutHistoryFormat.actual(
          item(metres: 402.336),
          PreferredUnit.imperial,
        ),
        '440 yd',
      );
      expect(
        WorkoutHistoryFormat.actual(
          item(metres: 1609.344, seconds: 480),
          PreferredUnit.imperial,
        ),
        '1 mi · 480 s · 8:00 /mi',
      );
    });
  });

  Future<DriftWorkoutHistoryRepository> seed(AppDatabase db) async {
    final date = DateTime(2026, 12, 20);
    await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: 'session',
            source: 'standalone',
            name: 'Erg day',
            startedAt: date,
            completedAt: Value(date.add(const Duration(hours: 1))),
            status: 'completed',
            createdAt: date,
            updatedAt: date,
          ),
        );
    await db
        .into(db.workoutSessionExercises)
        .insert(
          WorkoutSessionExercisesCompanion.insert(
            id: 'exercise',
            workoutSessionId: 'session',
            exerciseId: 1112,
            exerciseNameSnapshot: 'Row erg',
            sortOrder: 0,
            loggingType: Value(ExerciseLoggingType.distance.dbValue),
          ),
        );
    await db
        .into(db.setLogs)
        .insert(
          SetLogsCompanion.insert(
            id: 'set',
            workoutSessionExerciseId: 'exercise',
            exerciseId: 1112,
            performedAt: date,
            setIndex: 0,
            actualDistanceMeters: const Value(2000),
            actualDurationSeconds: const Value(480),
            completed: const Value(true),
            createdAt: date,
            updatedAt: date,
          ),
        );
    return DriftWorkoutHistoryRepository(
      workoutSessionDao: WorkoutSessionDao(db),
      workoutSessionExerciseDao: WorkoutSessionExerciseDao(db),
      setLogDao: SetLogDao(db),
    );
  }

  Future<void> pump(
    WidgetTester tester,
    DriftWorkoutHistoryRepository repository, {
    PreferredUnit unit = PreferredUnit.metric,
  }) async {
    final router = GoRouter(
      initialLocation: '/history',
      routes: [
        GoRoute(
          path: '/history',
          builder: (_, _) =>
              const WorkoutHistoryDetailScreen(sessionId: 'session'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.workoutHistoryRepositoryProvider.overrideWithValue(
            repository,
          ),
          AnalyticsViewProviders.unitsProvider.overrideWithValue(
            AsyncData(unit),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('history_correct_set')));
    await tester.pumpAndSettle();
  }

  Finder field(String key) => find.descendant(
    of: find.byKey(ValueKey('history_correction_$key')),
    matching: find.byType(TextField),
  );

  Future<void> save(WidgetTester tester) async {
    final button = find.byKey(const Key('history_save_correction'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('distance corrections need a distance; time is optional', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = await seed(db);
    await pump(tester, repository);

    expect(
      find.byKey(const ValueKey('history_correction_Actual reps')),
      findsNothing,
    );
    expect(find.text(WorkoutHistoryStrings.distanceIn('m')), findsOneWidget);
    // Only the time is marked optional; the distance is required.
    expect(
      find.descendant(
        of: find.byKey(
          ValueKey('history_correction_${WorkoutHistoryStrings.seconds}'),
        ),
        matching: find.text(AppStrings.customExerciseInstructionsOptional),
      ),
      findsOneWidget,
    );
    expect(
      find.text(AppStrings.customExerciseInstructionsOptional),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextField>(field(WorkoutHistoryStrings.meters))
          .controller!
          .text,
      '2000',
    );

    await tester.enterText(field(WorkoutHistoryStrings.meters), '');
    await save(tester);
    expect(
      find.text(AppErrorStrings.workoutHistoryCorrectionInvalid),
      findsOneWidget,
    );

    await tester.enterText(field(WorkoutHistoryStrings.meters), '2500');
    await tester.enterText(field(WorkoutHistoryStrings.seconds), '');
    await save(tester);
    final set = (await repository.getSessionDetail(
      'session',
    ))!.exercises.single.sets.single;
    expect(set.actualDistanceMeters, 2500);
    expect(set.actualDurationSeconds, isNull);
  });

  testWidgets('imperial corrections are typed in yards and saved in metres', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = await seed(db);
    await pump(tester, repository, unit: PreferredUnit.imperial);

    expect(find.text(WorkoutHistoryStrings.distanceIn('yd')), findsOneWidget);
    expect(
      tester
          .widget<TextField>(field(WorkoutHistoryStrings.meters))
          .controller!
          .text,
      '2187',
    );
    await tester.enterText(field(WorkoutHistoryStrings.meters), '2200');
    await save(tester);
    final set = (await repository.getSessionDetail(
      'session',
    ))!.exercises.single.sets.single;
    expect(set.actualDistanceMeters, closeTo(2011.68, 1e-6));
    expect(set.actualDurationSeconds, 480);
  });

  testWidgets('saving without touching the distance keeps it exact', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = await seed(db);
    await pump(tester, repository, unit: PreferredUnit.imperial);
    await tester.enterText(field(WorkoutHistoryStrings.seconds), '470');
    await save(tester);
    final set = (await repository.getSessionDetail(
      'session',
    ))!.exercises.single.sets.single;
    expect(set.actualDistanceMeters, 2000);
    expect(set.actualDurationSeconds, 470);
  });

  testWidgets('imperial weight corrections use pounds; untouched stays exact', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final date = DateTime(2026, 12, 20);
    await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: 'session',
            source: 'standalone',
            name: 'Squat day',
            startedAt: date,
            completedAt: Value(date.add(const Duration(hours: 1))),
            status: 'completed',
            createdAt: date,
            updatedAt: date,
          ),
        );
    await db
        .into(db.workoutSessionExercises)
        .insert(
          WorkoutSessionExercisesCompanion.insert(
            id: 'exercise',
            workoutSessionId: 'session',
            exerciseId: 7,
            exerciseNameSnapshot: 'Squat',
            sortOrder: 0,
          ),
        );
    await db
        .into(db.setLogs)
        .insert(
          SetLogsCompanion.insert(
            id: 'set',
            workoutSessionExerciseId: 'exercise',
            exerciseId: 7,
            performedAt: date,
            setIndex: 0,
            actualReps: const Value(5),
            actualWeightKg: const Value(100),
            completed: const Value(true),
            createdAt: date,
            updatedAt: date,
          ),
        );
    final repository = DriftWorkoutHistoryRepository(
      workoutSessionDao: WorkoutSessionDao(db),
      workoutSessionExerciseDao: WorkoutSessionExerciseDao(db),
      setLogDao: SetLogDao(db),
    );
    await pump(tester, repository, unit: PreferredUnit.imperial);

    expect(
      find.text(
        '${AppStrings.actualWeight} (${AppStrings.imperialWeightUnit})',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(field(AppStrings.actualWeight)).controller!.text,
      '220.46',
    );
    await tester.enterText(field(AppStrings.actualReps), '6');
    await save(tester);
    var set = (await repository.getSessionDetail(
      'session',
    ))!.exercises.single.sets.single;
    expect(set.actualWeightKg, 100);
    expect(set.actualReps, 6);

    await tester.tap(find.byKey(const ValueKey('history_correct_set')));
    await tester.pumpAndSettle();
    await tester.enterText(field(AppStrings.actualWeight), '225');
    await save(tester);
    set = (await repository.getSessionDetail(
      'session',
    ))!.exercises.single.sets.single;
    expect(set.actualWeightKg, closeTo(102.0582, 1e-4));
  });
}
