import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/exercise_history_strings.dart';
import 'package:aedify/features/analytics/application/strength_baseline_providers.dart';
import 'package:aedify/features/analytics/presentation/analytics_exercise_history_screen.dart';
import 'package:aedify/features/analytics/presentation/analytics_screen.dart';
import 'package:aedify/features/analytics/presentation/widgets/exercise_history_chart.dart';
import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/data/drift_onboarding_repository.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/profile_strength_lift.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'profile maxes survive native migration and open their real exercise analytics offline',
    (tester) async {
      final previousHttp = HttpOverrides.current;
      final blocked = _BlockedHttp();
      HttpOverrides.global = blocked;
      final root = await (await getTemporaryDirectory()).createTemp(
        'aedify_strength_',
      );
      final file = File(p.join(root.path, 'fixture.sqlite'));
      var db = AppDatabase(NativeDatabase(file));
      ProviderContainer create() => ProviderContainer(
        overrides: [
          AppProviders.appDatabaseProvider.overrideWithValue(db),
          AppProviders.localFileStoreProvider.overrideWithValue(
            LocalFileStore(basePath: root.path),
          ),
          AppProviders.firebaseAuthServiceProvider.overrideWith(
            (_) => throw StateError('Firebase must remain unused'),
          ),
          AppProviders.firebaseStorageClientProvider.overrideWith(
            (_) => throw StateError('Firebase must remain unused'),
          ),
        ],
      );
      var container = create();
      final router = GoRouter(
        initialLocation: AppRoutes.analytics().path,
        routes: [
          GoRoute(
            path: AppRoutes.analytics().path,
            name: AppRoutes.analytics().name,
            builder: (_, _) => const AnalyticsScreen(),
          ),
          GoRoute(
            path: AppRoutes.analyticsExerciseHistory().path,
            name: AppRoutes.analyticsExerciseHistory().name,
            builder: (_, state) => AnalyticsExerciseHistoryScreen(
              exerciseId: int.parse(state.pathParameters['id']!),
            ),
          ),
        ],
      );
      try {
        await _StrengthExercises.seed(db);
        await DriftOnboardingRepository(database: db).completeOnboarding(
          const OnboardingDraft(
            experienceLevel: ExperienceLevel.intermediate,
            bench1RmKg: 80,
            squat1RmKg: 120,
            deadlift1RmKg: 140,
          ),
        );
        final original = await db.select(db.strengthAnchors).get();
        // Simulate the previously released profile links in an isolated v21 store.
        for (final lift in ProfileStrengthLift.values) {
          await db.customStatement(
            'UPDATE strength_anchors SET exercise_id = ? WHERE id = ?',
            [lift.legacyExerciseId, lift.anchorId],
          );
        }
        await db.customStatement('PRAGMA user_version = 21');
        container.dispose();
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        container = create();
        final baselines = await container
            .read(StrengthBaselineProviders.repository)
            .watch()
            .first;
        expect(baselines.map((b) => b.exerciseId), [4, 8, 39]);
        expect(baselines.map((b) => b.weightKg), [80, 120, 140]);
        expect(
          baselines.map((b) => b.recordedAt),
          ProfileStrengthLift.values.map(
            (lift) =>
                original.singleWhere((a) => a.id == lift.anchorId).loggedAt,
          ),
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(
              key: const Key('strength_capture'),
              child: MaterialApp.router(
                theme: AppTheme.lightTheme,
                routerConfig: router,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AnalyticsStrings.startingStrength), findsOneWidget);
        await _StrengthCapture.save(tester, 'aedify_strength_dashboard.png');
        for (final baseline in baselines) {
          final link = find.byKey(
            ValueKey('strength_baseline_${baseline.exerciseId}'),
          );
          await tester.scrollUntilVisible(
            link,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(link);
          await tester.pumpAndSettle();
          expect(
            find.text(ExerciseHistoryStrings.title(baseline.exerciseName)),
            findsOneWidget,
          );
          final chartFinder = find.byType(ExerciseHistoryChart);
          await tester.scrollUntilVisible(
            chartFinder,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          if (baseline.exerciseId == 4) {
            await _StrengthCapture.save(tester, 'aedify_strength_exercise.png');
          }
          final chart = tester.widget<ExerciseHistoryChart>(chartFinder);
          expect(chart.reference?.value, baseline.weightKg);
          expect(chart.reference?.date, baseline.recordedAt);
          expect(chart.referenceLabel, ExerciseHistoryStrings.profileMax);
          expect(tester.takeException(), isNull);
          router.pop();
          await tester.pumpAndSettle();
        }
        expect(await db.select(db.setLogs).get(), isEmpty);
        expect(await db.select(db.workoutSessions).get(), isEmpty);
        expect(blocked.attempts, 0);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        container.dispose();
        await db.close();
        await root.delete(recursive: true);
        HttpOverrides.global = previousHttp;
      }
    },
  );
}

/// The three catalogue exercises that profile maxes link to.
abstract final class _StrengthExercises {
  static const _names = {
    ProfileStrengthLift.bench: 'Barbell Bench Press',
    ProfileStrengthLift.squat: 'Barbell Squat',
    ProfileStrengthLift.deadlift: 'Barbell Deadlift',
  };

  static Future<void> seed(AppDatabase db) async {
    final now = DateTime.utc(2026);
    for (final MapEntry(key: lift, value: name) in _names.entries) {
      await db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              id: Value(lift.exerciseId),
              source: 'musclewiki',
              name: name,
              nameNormalized: name.toLowerCase(),
              primaryMusclesJson: '[]',
              muscleGroupsJson: '[]',
              modality: 'strength',
              gripsJson: '[]',
              stepsJson: '[]',
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
  }
}

class _BlockedHttp extends HttpOverrides {
  int attempts = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('HTTP is blocked in local strength acceptance');
  }
}

abstract final class _StrengthCapture {
  static Future<void> save(WidgetTester tester, String name) async {
    await tester.pump();
    final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
      find.byKey(const Key('strength_capture')),
    );
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    await File(
      p.join((await getTemporaryDirectory()).path, name),
    ).writeAsBytes(bytes!.buffer.asUint8List());
  }
}
