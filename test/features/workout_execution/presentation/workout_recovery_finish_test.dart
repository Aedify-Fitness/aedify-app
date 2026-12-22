import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/workout_execution/presentation/workout_runner_screen.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

abstract final class _RecoveryFixture {
  static Future<void> seed(AppDatabase db) async {
    final at = DateTime.now().subtract(const Duration(hours: 3));
    await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: 'session',
            source: 'standalone',
            name: 'Upper A',
            startedAt: at,
            status: 'in_progress',
            createdAt: at,
            updatedAt: at,
          ),
        );
    await db
        .into(db.workoutSessionExercises)
        .insert(
          WorkoutSessionExercisesCompanion.insert(
            id: 'exercise',
            workoutSessionId: 'session',
            exerciseId: 7,
            exerciseNameSnapshot: 'Bench press',
            sortOrder: 0,
          ),
        );
    for (var index = 0; index < 2; index++) {
      await db
          .into(db.setLogs)
          .insert(
            SetLogsCompanion.insert(
              id: 'set-$index',
              workoutSessionExerciseId: 'exercise',
              exerciseId: 7,
              performedAt: at,
              setIndex: index,
              actualReps: const Value(8),
              actualWeightKg: const Value(40),
              completed: Value(index == 0),
              createdAt: at,
              updatedAt: at,
            ),
          );
    }
  }
}

void main() {
  testWidgets('a recovery launch saves the workout with the given duration', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [AppProviders.appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await _RecoveryFixture.seed(db);
    final summaries = <String>[];
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const WorkoutRunnerScreen.resume(
            launchedSessionId: 'session',
            finishDurationSeconds: 1440,
          ),
        ),
        for (final route in [
          AppRoutes.sessionComplete(),
          AppRoutes.finishEarlySummary(),
        ])
          GoRoute(
            path: route.path,
            name: route.name,
            builder: (_, _) {
              summaries.add(route.name);
              return const Scaffold(body: Text('summary'));
            },
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final saved = await (db.select(
      db.workoutSessions,
    )..where((row) => row.id.equals('session'))).getSingle();
    expect(saved.status, 'completed');
    expect(saved.durationSeconds, 1440);
    expect(summaries, [AppRoutes.finishEarlySummary().name]);
    expect(find.text('summary'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
