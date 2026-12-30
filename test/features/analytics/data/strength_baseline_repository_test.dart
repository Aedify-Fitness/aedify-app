import 'dart:convert';
import 'dart:io';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/strength_anchor_dao.dart';
import 'package:aedify/core/db/daos/user_profile_dao.dart';
import 'package:aedify/core/db/profile_strength_anchor_writer.dart';
import 'package:aedify/features/analytics/data/drift_analytics_repository.dart';
import 'package:aedify/features/analytics/data/strength_baseline_repository.dart';
import 'package:aedify/features/analytics/domain/analytics_query_failure.dart';
import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/data/drift_onboarding_repository.dart';
import 'package:aedify/features/profile/data/drift_profile_repository.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/profile_strength_lift.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final date = DateTime.utc(2026, 10, 1, 12);
  late AppDatabase db;
  late StrengthAnchorDao dao;
  late StrengthBaselineRepository repository;
  final names = ['Barbell Bench Press', 'Barbell Squat', 'Barbell Deadlift'];

  Future<void> seedExercises() async {
    for (var i = 0; i < 3; i++) {
      await db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              id: Value(ProfileStrengthLift.values[i].exerciseId),
              source: 'musclewiki',
              name: names[i],
              nameNormalized: names[i].toLowerCase(),
              primaryMusclesJson: '[]',
              muscleGroupsJson: '[]',
              modality: 'strength',
              gripsJson: '[]',
              stepsJson: '[]',
              createdAt: date,
              updatedAt: date,
            ),
          );
    }
  }

  Future<void> save({
    double? bench = 80,
    double? squat = 120,
    double? deadlift = 140,
    DateTime? at,
  }) => db.inTransaction(
    () => ProfileStrengthAnchorWriter.save(dao, {
      ProfileStrengthLift.bench: bench,
      ProfileStrengthLift.squat: squat,
      ProfileStrengthLift.deadlift: deadlift,
    }, at ?? date),
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    dao = StrengthAnchorDao(db);
    repository = StrengthBaselineRepository(db);
    await seedExercises();
  });
  tearDown(() => db.close());

  test('canonical identities match the published catalogue', () async {
    final json =
        jsonDecode(
              await File(
                'test/fixtures/exercise_library/catalogue/exercises.json',
              ).readAsString(),
            )
            as Map<String, dynamic>;
    final exercises = json['exercises'] as List;
    for (var i = 0; i < 3; i++) {
      final exercise = exercises.cast<Map<String, dynamic>>().singleWhere(
        (e) => e['id'] == ProfileStrengthLift.values[i].exerciseId,
      );
      expect(exercise['name'], names[i]);
    }
  });

  test(
    'onboarding completion and profile edits link all three maxes without training logs',
    () async {
      final onboarding = DriftOnboardingRepository(database: db);
      await onboarding.completeOnboarding(
        const OnboardingDraft(
          experienceLevel: ExperienceLevel.intermediate,
          bench1RmKg: 80,
          squat1RmKg: 120,
          deadlift1RmKg: 140,
        ),
      );
      final reloaded = (await onboarding.loadOnboardingDraft())!;
      expect(
        [reloaded.bench1RmKg, reloaded.squat1RmKg, reloaded.deadlift1RmKg],
        [80, 120, 140],
      );
      final baselines = await repository.watch().first;
      expect(baselines.map((b) => b.exerciseId), [4, 8, 39]);
      expect(baselines.map((b) => b.exerciseName), names);
      final original = await dao.getAllAnchors();
      final profile = DriftProfileRepository(
        database: db,
        userProfileDao: UserProfileDao(db),
        strengthAnchorDao: dao,
      );
      const draft = ProfileEditDraft(
        experienceLevel: ExperienceLevel.intermediate,
        bench1RmKg: 80,
        squat1RmKg: 120,
        deadlift1RmKg: 140,
      );
      await profile.saveProfile(draft.copyWith(displayName: 'Fixture'));
      final unchanged = await dao.getAllAnchors();
      expect(unchanged.map((a) => a.loggedAt), original.map((a) => a.loggedAt));
      expect(
        unchanged.map((a) => a.updatedAt),
        original.map((a) => a.updatedAt),
      );
      await profile.saveProfile(draft.copyWith(clearBench1RmKg: true));
      expect((await profile.getProfile())!.bench1RmKg, isNull);
      expect((await repository.watch().first).map((b) => b.exerciseId), [
        8,
        39,
      ]);
      expect(
        await DriftAnalyticsRepository(db).loadCompletedWorkingSets(),
        isEmpty,
      );
      expect(await db.select(db.setLogs).get(), isEmpty);
      expect(await db.select(db.workoutSessions).get(), isEmpty);
    },
  );

  test(
    'stream follows edits, clears and catalogue changes; unchanged saves retain dates',
    () async {
      await save();
      final events = repository.watch().asBroadcastStream();
      final first = await events.first;
      expect(first.first.recordedAt.toUtc(), date);
      final changed = events.firstWhere((e) => e.first.weightKg == 85);
      final later = date.add(const Duration(days: 3));
      await save(bench: 85, at: later);
      expect((await changed).first.recordedAt.toUtc(), later);
      await save(bench: 85, at: later.add(const Duration(days: 1)));
      expect((await repository.watch().first).first.recordedAt.toUtc(), later);
      final cleared = events.firstWhere((e) => e.length == 2);
      await save(bench: null);
      expect((await cleared).map((e) => e.exerciseId), [8, 39]);
      final archived = events.firstWhere((e) => e.length == 1);
      await (db.update(db.exercises)..where((e) => e.id.equals(8))).write(
        ExercisesCompanion(deletedAt: Value(later)),
      );
      expect((await archived).single.exerciseId, 39);
    },
  );

  test(
    'excludes null, invalid, missing-date, unrelated, estimated and log-derived anchors',
    () async {
      await save();
      Future<void> patch(StrengthAnchorsCompanion value) => (db.update(
        db.strengthAnchors,
      )..where((a) => a.exerciseId.equals(4))).write(value);
      for (final value in [
        const StrengthAnchorsCompanion(weightKg: Value(null)),
        const StrengthAnchorsCompanion(weightKg: Value(-1)),
        const StrengthAnchorsCompanion(weightKg: Value(0)),
        const StrengthAnchorsCompanion(weightKg: Value(double.infinity)),
        const StrengthAnchorsCompanion(loggedAt: Value(null)),
        const StrengthAnchorsCompanion(source: Value('estimated')),
        const StrengthAnchorsCompanion(anchorType: Value('estimated_1rm')),
        const StrengthAnchorsCompanion(sourceSetLogId: Value('actual-set')),
        const StrengthAnchorsCompanion(id: Value('unrelated-anchor')),
      ]) {
        await patch(
          const StrengthAnchorsCompanion(
            id: Value('known_1rm_1'),
            weightKg: Value(80),
            loggedAt: Value.absent(),
            source: Value('user_entered'),
            anchorType: Value('known_1rm'),
            sourceSetLogId: Value(null),
          ),
        );
        await patch(StrengthAnchorsCompanion(loggedAt: Value(date)));
        await patch(value);
        expect((await repository.watch().first).map((b) => b.exerciseId), [
          8,
          39,
        ]);
      }
    },
  );

  test('database errors are replaced by a safe failure', () async {
    await db.customStatement('DROP TABLE strength_anchors');
    await expectLater(
      repository.watch().first,
      throwsA(AnalyticsQueryFailure.unavailable),
    );
  });

  test(
    'v21 correction preserves values, dates and unrelated provenance, including reopen',
    () async {
      final root = await Directory.systemTemp.createTemp('strength_migration_');
      addTearDown(() => root.delete(recursive: true));
      final file = File(p.join(root.path, 'fixture.sqlite'));
      var fixture = AppDatabase(NativeDatabase(file));
      for (var i = 0; i < 3; i++) {
        final lift = ProfileStrengthLift.values[i];
        await fixture
            .into(fixture.strengthAnchors)
            .insert(
              StrengthAnchorsCompanion.insert(
                id: lift.anchorId,
                exerciseId: lift.legacyExerciseId,
                anchorType: 'known_1rm',
                weightKg: Value(80.0 + i),
                source: 'user_entered',
                loggedAt: Value(date),
                createdAt: date,
                updatedAt: date,
              ),
            );
      }
      await fixture
          .into(fixture.strengthAnchors)
          .insert(
            StrengthAnchorsCompanion.insert(
              id: 'unrelated',
              exerciseId: 1,
              anchorType: 'known_1rm',
              weightKg: const Value(50),
              source: 'user_entered',
              loggedAt: Value(date),
              createdAt: date,
              updatedAt: date,
            ),
          );
      await fixture.customStatement('PRAGMA user_version = 21');
      await fixture.close();
      for (var reopen = 0; reopen < 2; reopen++) {
        fixture = AppDatabase(NativeDatabase(file));
        final anchors = await fixture.select(fixture.strengthAnchors).get();
        for (var i = 0; i < 3; i++) {
          final lift = ProfileStrengthLift.values[i];
          final row = anchors.singleWhere((a) => a.id == lift.anchorId);
          expect(row.exerciseId, lift.exerciseId);
          expect(row.weightKg, 80.0 + i);
          expect(row.loggedAt!.toUtc(), date);
          expect(row.createdAt.toUtc(), date);
          expect(row.updatedAt.toUtc(), date);
        }
        expect(anchors.singleWhere((a) => a.id == 'unrelated').exerciseId, 1);
        expect(await fixture.select(fixture.setLogs).get(), isEmpty);
        expect(
          (await fixture.select(fixture.schemaMigrationsLog).get()).where(
            (m) => m.fromVersion == 21 && m.toVersion == 26,
          ),
          hasLength(1),
        );
        await fixture.close();
      }
    },
  );
}
