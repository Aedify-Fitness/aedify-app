import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/shared/constants/db_constants.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';
import 'package:path/path.dart' as p;

void main() {
  group('Migration', () {
    test('v25 upgrade keeps data and adds the AI tables', () async {
      final root = await Directory.systemTemp.createTemp('ai_v26_');
      addTearDown(() => root.delete(recursive: true));
      final file = File(p.join(root.path, 'fixture.sqlite'));
      final original = AppDatabase(NativeDatabase(file));
      final now = DateTime.utc(2026, 12, 30);
      await original
          .into(original.savedWorkouts)
          .insert(
            SavedWorkoutsCompanion.insert(
              id: 'kept',
              name: 'Kept',
              source: 'custom',
              creationMethod: 'manual',
              createdAt: now,
              updatedAt: now,
            ),
          );
      const tables = [
        'chat_threads',
        'chat_messages',
        'ai_generation_snapshots',
        'structured_output_validation_events',
        'ai_consent_records',
      ];
      for (final table in tables) {
        await original.customStatement('DROP TABLE $table');
      }
      await original.customStatement('PRAGMA user_version = 25');
      await original.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      expect(
        (await upgraded.select(upgraded.savedWorkouts).get()).single.id,
        'kept',
      );
      for (final table in tables) {
        expect(
          await upgraded.customSelect('SELECT * FROM $table').get(),
          isEmpty,
        );
      }
      expect(
        await upgraded
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' AND name "
              "IN ('chat_messages_thread', 'structured_output_events_snapshot')",
            )
            .get(),
        hasLength(2),
      );
    });
    test('v26 upgrade adds the style of saved workouts', () async {
      final root = await Directory.systemTemp.createTemp('style_v27_');
      addTearDown(() => root.delete(recursive: true));
      final file = File(p.join(root.path, 'fixture.sqlite'));
      final original = AppDatabase(NativeDatabase(file));
      final now = DateTime.utc(2026, 12, 31);
      await original
          .into(original.savedWorkouts)
          .insert(
            SavedWorkoutsCompanion.insert(
              id: 'w1',
              name: 'Kept',
              source: 'custom',
              creationMethod: 'manual',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await original.customStatement(
        'ALTER TABLE saved_workouts DROP COLUMN training_style',
      );
      await original.customStatement('PRAGMA user_version = 26');
      await original.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      final row = (await upgraded.select(upgraded.savedWorkouts).get()).single;
      expect(row.name, 'Kept');
      expect(row.trainingStyle, isNull);
    });
    test(
      'v24 upgrade keeps the reminder and leaves its time unset (08:00)',
      () async {
        final root = await Directory.systemTemp.createTemp('reminder_v25_');
        addTearDown(() => root.delete(recursive: true));
        final file = File(p.join(root.path, 'fixture.sqlite'));
        final original = AppDatabase(NativeDatabase(file));
        final now = DateTime.utc(2026, 12, 23);
        await original
            .into(original.progressMediaReminderSettings)
            .insert(
              ProgressMediaReminderSettingsCompanion.insert(
                enabled: const Value(true),
                cadence: const Value('monthly'),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await original.customStatement(
          'ALTER TABLE progress_media_reminder_settings '
          'DROP COLUMN remind_at_minutes',
        );
        await original.customStatement('PRAGMA user_version = 24');
        await original.close();

        final upgraded = AppDatabase(NativeDatabase(file));
        addTearDown(upgraded.close);
        final row =
            (await upgraded
                    .select(upgraded.progressMediaReminderSettings)
                    .get())
                .single;
        expect(row.enabled, isTrue);
        expect(row.cadence, 'monthly');
        expect(row.remindAtMinutes, isNull);
        expect(
          (await upgraded.select(upgraded.schemaMigrationsLog).get()).any(
            (m) => m.fromVersion == 24 && m.toVersion == 27,
          ),
          isTrue,
        );
      },
    );
    test(
      'v23 upgrade keeps exercises and adds the custom exercise fields',
      () async {
        final root = await Directory.systemTemp.createTemp('custom_v24_');
        addTearDown(() => root.delete(recursive: true));
        final file = File(p.join(root.path, 'fixture.sqlite'));
        final original = AppDatabase(NativeDatabase(file));
        final now = DateTime.utc(2026, 12, 22);
        await original
            .into(original.exercises)
            .insert(
              ExercisesCompanion.insert(
                id: const Value(-1),
                isCustom: const Value(true),
                source: 'custom',
                name: 'Landmine press',
                nameNormalized: 'landmine press',
                primaryMusclesJson: '["Shoulders"]',
                muscleGroupsJson: '["Shoulders"]',
                modality: 'strength',
                gripsJson: '[]',
                stepsJson: '[]',
                userNotes: const Value('Keep ribs down'),
                createdAt: now,
                updatedAt: now,
              ),
            );
        for (final column in [
          'secondary_muscles_json',
          'is_unilateral',
          'demo_media_path',
          'demo_media_type',
        ]) {
          await original.customStatement(
            'ALTER TABLE exercises DROP COLUMN $column',
          );
        }
        await original.customStatement('PRAGMA user_version = 23');
        await original.close();

        final upgraded = AppDatabase(NativeDatabase(file));
        addTearDown(upgraded.close);
        final row = (await upgraded.select(upgraded.exercises).get()).single;
        expect(row.name, 'Landmine press');
        expect(row.userNotes, 'Keep ribs down');
        expect(row.secondaryMusclesJson, isNull);
        expect(row.isUnilateral, isFalse);
        expect(row.demoMediaPath, isNull);
        expect(row.demoMediaType, isNull);
        expect(
          (await upgraded.select(upgraded.schemaMigrationsLog).get()).any(
            (m) => m.fromVersion == 23 && m.toVersion == 27,
          ),
          isTrue,
        );
      },
    );
    test(
      'v22 upgrade keeps saved workouts and defaults them to not favourite',
      () async {
        final root = await Directory.systemTemp.createTemp('favourite_v23_');
        addTearDown(() => root.delete(recursive: true));
        final file = File(p.join(root.path, 'fixture.sqlite'));
        final original = AppDatabase(NativeDatabase(file));
        final now = DateTime.utc(2026, 12, 20);
        await original
            .into(original.savedWorkouts)
            .insert(
              SavedWorkoutsCompanion.insert(
                id: 'upper',
                name: 'Upper A',
                source: 'manual',
                creationMethod: 'manual',
                createdAt: now,
                updatedAt: now,
              ),
            );
        await original.customStatement(
          'ALTER TABLE saved_workouts DROP COLUMN is_favorite',
        );
        await original.customStatement('PRAGMA user_version = 22');
        await original.close();

        final upgraded = AppDatabase(NativeDatabase(file));
        addTearDown(upgraded.close);
        final row =
            (await upgraded.select(upgraded.savedWorkouts).get()).single;
        expect(row.id, 'upper');
        expect(row.name, 'Upper A');
        expect(row.isFavorite, isFalse);
        expect(
          (await upgraded.select(upgraded.schemaMigrationsLog).get()).any(
            (m) => m.fromVersion == 22 && m.toVersion == 27,
          ),
          isTrue,
        );
      },
    );
    test(
      'v20 measurement upgrade preserves historical values and adds nullable manual metrics',
      () async {
        final root = await Directory.systemTemp.createTemp('measurement_v21_');
        addTearDown(() => root.delete(recursive: true));
        final file = File(p.join(root.path, 'fixture.sqlite'));
        final original = AppDatabase(NativeDatabase(file));
        final now = DateTime.utc(2026, 11, 6);
        await original
            .into(original.bodyMeasurements)
            .insert(
              BodyMeasurementsCompanion.insert(
                id: 'historical',
                measuredAt: now,
                bodyweightKg: const Value(75),
                waistCm: const Value(81),
                notes: const Value('PRIVATE_MEASUREMENT_NOTE'),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await original.customStatement(
          'ALTER TABLE body_measurements DROP COLUMN body_fat_percent',
        );
        await original.customStatement(
          'ALTER TABLE body_measurements DROP COLUMN neck_cm',
        );
        await original.customStatement('PRAGMA user_version = 20');
        await original.close();
        final upgraded = AppDatabase(NativeDatabase(file));
        final row =
            (await upgraded.select(upgraded.bodyMeasurements).get()).single;
        expect(row.id, 'historical');
        expect(row.bodyweightKg, 75);
        expect(row.waistCm, 81);
        expect(row.notes, 'PRIVATE_MEASUREMENT_NOTE');
        expect(row.measuredAt.toUtc(), now);
        expect(row.bodyFatPercent, isNull);
        expect(row.neckCm, isNull);
        await upgraded
            .update(upgraded.bodyMeasurements)
            .write(
              const BodyMeasurementsCompanion(
                bodyFatPercent: Value(20),
                neckCm: Value(38),
              ),
            );
        expect(
          (await upgraded.select(upgraded.bodyMeasurements).get())
              .single
              .neckCm,
          38,
        );
        expect(
          (await upgraded.select(upgraded.schemaMigrationsLog).get()).any(
            (m) => m.fromVersion == 20 && m.toVersion == 27,
          ),
          isTrue,
        );
        await upgraded.close();
      },
    );
    test(
      'v19 upgrade preserves every existing table and creates empty media storage',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'progress_v20_',
        );
        addTearDown(() => directory.delete(recursive: true));
        final file = File(p.join(directory.path, 'fixture.sqlite'));
        final original = AppDatabase(NativeDatabase(file));
        final now = DateTime.utc(2026, 11, 4);
        await original
            .into(original.userProfile)
            .insert(
              UserProfileCompanion.insert(
                name: const Value('Synthetic profile'),
                experienceLevel: 'beginner',
                createdAt: now,
                updatedAt: now,
              ),
            );
        await original
            .into(original.setLogs)
            .insert(
              SetLogsCompanion.insert(
                id: 'set',
                workoutSessionExerciseId: 'session-exercise',
                exerciseId: 1,
                performedAt: now,
                setIndex: 0,
                actualReps: const Value(8),
                actualWeightKg: const Value(40),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await original
            .into(original.localFileRecords)
            .insert(
              LocalFileRecordsCompanion.insert(
                category: 'audio-cache',
                ownerType: 'exercise',
                ownerId: const Value('1'),
                localRelativePath: 'audio-cache/synthetic.mp3',
                fileSizeBytes: 12,
                createdAt: now,
              ),
            );
        await original
            .into(original.plateauFlags)
            .insert(
              PlateauFlagsCompanion.insert(
                id: 'plateau',
                exerciseId: 1,
                status: 'dismissed',
                basisJson: '{}',
                firstDetectedAt: now,
                lastDetectedAt: now,
                dismissedAt: Value(now),
                createdAt: now,
                updatedAt: now,
              ),
            );
        for (final table in _MigrationFixtures.m6Tables) {
          await original.customStatement('DROP TABLE $table');
        }
        final before = await _MigrationFixtures.sourceRows(original);
        await original.customStatement('PRAGMA user_version = 19');
        await original.close();
        final upgraded = AppDatabase(NativeDatabase(file));
        expect(await _MigrationFixtures.sourceRows(upgraded), before);
        for (final table in _MigrationFixtures.m6Tables) {
          expect(
            await upgraded.customSelect('SELECT * FROM $table').get(),
            isEmpty,
          );
        }
        final columns = await upgraded
            .customSelect('PRAGMA table_info(progress_media_items)')
            .get();
        expect(
          columns.any(
            (column) => column.read<String>('type').toUpperCase() == 'BLOB',
          ),
          isFalse,
        );
        final logs = await upgraded.select(upgraded.schemaMigrationsLog).get();
        expect(
          logs
              .where((log) => log.fromVersion == 19 && log.toVersion == 27)
              .length,
          1,
        );
        await upgraded.close();
        final reopened = AppDatabase(NativeDatabase(file));
        addTearDown(reopened.close);
        expect(await _MigrationFixtures.sourceRows(reopened), before);
        expect(
          (await reopened.select(reopened.schemaMigrationsLog).get()).length,
          logs.length,
        );
      },
    );

    test(
      'v7 upgrade creates current training tables and preserves M3 data',
      () async {
        final directory = Directory.systemTemp.createTempSync('m3_upgrade_');
        addTearDown(() => directory.delete(recursive: true));
        final file = File(p.join(directory.path, 'database.sqlite'));
        final original = AppDatabase(NativeDatabase(file));
        final now = DateTime(2026, 10, 24);
        await original
            .into(original.userProfile)
            .insert(
              UserProfileCompanion.insert(
                name: const Value('Migration fixture'),
                experienceLevel: 'beginner',
                preferredUnits: const Value('imperial'),
                onboardingCompleted: const Value(true),
                favoriteExerciseIdsJson: const Value('[42]'),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await original
            .into(original.exercises)
            .insert(
              ExercisesCompanion.insert(
                id: const Value(42),
                source: 'musclewiki',
                name: 'Fixture push-up',
                nameNormalized: 'fixture push-up',
                primaryMusclesJson: '["chest"]',
                muscleGroupsJson: '["chest"]',
                modality: 'strength',
                equipment: const Value('bodyweight'),
                gripsJson: '[]',
                stepsJson: '["Lower and press."]',
                isFavorite: const Value(true),
                createdAt: now,
                updatedAt: now,
              ),
            );
        final originalProfile =
            (await original.select(original.userProfile).get()).single;
        final originalExercise =
            (await original.select(original.exercises).get()).single;
        for (final table in _MigrationFixtures.m4Tables) {
          await original.customStatement('DROP TABLE $table');
        }
        await original.customStatement(
          'ALTER TABLE exercises DROP COLUMN logging_type',
        );
        await original.customStatement('PRAGMA user_version = 7');
        await original.close();

        final upgraded = AppDatabase(NativeDatabase(file));
        addTearDown(upgraded.close);
        final profile =
            (await upgraded.select(upgraded.userProfile).get()).single;
        final exercise =
            (await upgraded.select(upgraded.exercises).get()).single;
        expect(profile, originalProfile);
        expect(
          exercise.toJson()..remove('loggingType'),
          originalExercise.toJson()..remove('loggingType'),
        );
        expect(exercise.loggingType, 'repsOnly');
        for (final table in _MigrationFixtures.m4Tables) {
          final row = await upgraded
              .customSelect('SELECT COUNT(*) AS count FROM $table')
              .getSingle();
          expect(
            row.read<int>('count'),
            0,
            reason: '$table must exist after upgrade',
          );
        }
        final columns = await upgraded
            .customSelect('PRAGMA table_info(set_logs)')
            .get();
        for (final target in [
          'prescribed_rir',
          'prescribed_duration_seconds',
          'prescribed_distance_meters',
        ]) {
          final column = columns
              .where((row) => row.read<String>('name') == target)
              .single;
          expect(column.read<int>('notnull'), 0);
        }
        final sessionColumns = await upgraded
            .customSelect('PRAGMA table_info(workout_session_exercises)')
            .get();
        expect(
          sessionColumns
              .where((row) => row.read<String>('name') == 'logging_type')
              .single
              .read<int>('notnull'),
          0,
        );
        expect(
          (await upgraded.customSelect('PRAGMA user_version').getSingle())
              .read<int>('user_version'),
          27,
        );
        final logs = await upgraded.select(upgraded.schemaMigrationsLog).get();
        expect(
          logs.any((log) => log.fromVersion == 7 && log.toVersion == 27),
          isTrue,
        );
      },
    );

    test(
      'v17 upgrade retains logged actuals and adds nullable target snapshots',
      () async {
        final directory = Directory.systemTemp.createTempSync(
          'set_targets_migration_',
        );
        addTearDown(() => directory.delete(recursive: true));
        final file = File(p.join(directory.path, 'database.sqlite'));
        final original = AppDatabase(NativeDatabase(file));
        final now = DateTime(2026, 10, 24);
        await original
            .into(original.setLogs)
            .insert(
              SetLogsCompanion.insert(
                id: 'historical-set',
                workoutSessionExerciseId: 'exercise',
                exerciseId: 7,
                performedAt: now,
                setIndex: 0,
                createdAt: now,
                updatedAt: now,
                actualReps: const Value(8),
                actualWeightKg: const Value(40),
                actualDurationSeconds: const Value(60),
                actualDistanceMeters: const Value(100),
                actualRpe: const Value(8.5),
                actualRir: const Value(2),
              ),
            );
        await _MigrationFixtures.removeV18Columns(original);
        await original.customStatement('PRAGMA user_version = 17');
        await original.close();
        final upgraded = AppDatabase(NativeDatabase(file));
        addTearDown(upgraded.close);
        final log = (await upgraded.select(upgraded.setLogs).get()).single;
        expect(log.actualReps, 8);
        expect(log.actualWeightKg, 40);
        expect(log.actualDurationSeconds, 60);
        expect(log.actualDistanceMeters, 100);
        expect(log.actualRpe, 8.5);
        expect(log.actualRir, 2);
        expect(log.prescribedRir, isNull);
        expect(log.prescribedDurationSeconds, isNull);
        expect(log.prescribedDistanceMeters, isNull);
        expect(
          await upgraded.select(upgraded.workoutSessionExercises).get(),
          isEmpty,
        );
        expect(upgraded.schemaVersion, 27);
      },
    );

    test('v16 upgrade retains templates with empty workout goals', () async {
      final directory = Directory.systemTemp.createTempSync(
        'workout_goals_migration_',
      );
      final file = File(p.join(directory.path, 'database.sqlite'));
      final original = AppDatabase(NativeDatabase(file));
      final now = DateTime(2026);
      await original
          .into(original.programWorkoutTemplates)
          .insert(
            ProgramWorkoutTemplatesCompanion.insert(
              id: 'template',
              programId: 'programme',
              templateKey: 'template',
              name: 'Push',
              sortOrder: 0,
              createdAt: now,
              updatedAt: now,
            ),
          );
      await original.customStatement(
        'ALTER TABLE program_workout_templates DROP COLUMN goal_tags_json',
      );
      await _MigrationFixtures.removeV18Columns(original);
      await original.customStatement('PRAGMA user_version = 16');
      await original.close();
      final upgraded = AppDatabase(NativeDatabase(file));
      final template =
          (await upgraded.select(upgraded.programWorkoutTemplates).get())
              .single;
      expect(template.name, 'Push');
      expect(template.goalTagsJson, '[]');
      await upgraded.close();
      await directory.delete(recursive: true);
    });

    test(
      'v15 upgrade preserves blocks and starts with optional days unset',
      () async {
        final directory = Directory.systemTemp.createTempSync(
          'block_days_migration_',
        );
        final file = File(p.join(directory.path, 'database.sqlite'));
        final original = AppDatabase(NativeDatabase(file));
        await original
            .into(original.programTrainingBlocks)
            .insert(
              ProgramTrainingBlocksCompanion.insert(
                id: 'block',
                programId: 'programme',
                sortOrder: 0,
                name: 'Strength',
                weekCount: 3,
                focus: 'strength_biased',
              ),
            );
        await original.customStatement(
          'ALTER TABLE program_training_blocks DROP COLUMN training_days_json',
        );
        await original.customStatement(
          'ALTER TABLE program_workout_templates DROP COLUMN goal_tags_json',
        );
        await _MigrationFixtures.removeV18Columns(original);
        await original.customStatement('PRAGMA user_version = 15');
        await original.close();
        final upgraded = AppDatabase(NativeDatabase(file));
        final block =
            (await upgraded.select(upgraded.programTrainingBlocks).get())
                .single;
        expect(block.name, 'Strength');
        expect(block.weekCount, 3);
        expect(block.trainingDaysJson, '[]');
        await upgraded.close();
        await directory.delete(recursive: true);
      },
    );

    test('v14 upgrade adds blocks and preserves existing programmes', () async {
      final directory = Directory.systemTemp.createTempSync(
        'blocks_migration_',
      );
      final file = File(p.join(directory.path, 'database.sqlite'));
      final original = AppDatabase(NativeDatabase(file));
      final now = DateTime.now();
      await original
          .into(original.programs)
          .insert(
            ProgramsCompanion.insert(
              id: 'existing',
              name: 'Existing programme',
              source: 'manual',
              creationMethod: 'manual',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await original.customStatement('DROP TABLE program_training_blocks');
      await original.customStatement(
        'ALTER TABLE program_workout_templates DROP COLUMN goal_tags_json',
      );
      await _MigrationFixtures.removeV18Columns(original);
      await original.customStatement('PRAGMA user_version = 14');
      await original.close();
      final upgraded = AppDatabase(NativeDatabase(file));
      expect(
        (await upgraded.select(upgraded.programs).get()).single.name,
        'Existing programme',
      );
      expect(
        await upgraded.select(upgraded.programTrainingBlocks).get(),
        isEmpty,
      );
      final logs = await upgraded.select(upgraded.schemaMigrationsLog).get();
      expect(
        logs.any((entry) => entry.fromVersion == 14 && entry.toVersion == 27),
        isTrue,
      );
      await upgraded.close();
      await directory.delete(recursive: true);
    });

    test('onCreate seeds schema_meta and logs migration', () async {
      final db = AppDatabase(NativeDatabase.memory());

      final metaRows = await db.select(db.schemaMeta).get();
      expect(
        metaRows.map((row) => row.key).toSet(),
        containsAll({
          DbConstants.driftSchemaVersionKey,
          DbConstants.firebaseExerciseSupportedSchemaMinKey,
          DbConstants.firebaseExerciseSupportedSchemaMaxKey,
          DbConstants.lastSuccessfulExerciseLibraryVersionKey,
          DbConstants.shareSchemaSupportedVersionKey,
          DbConstants.aiOutputSchemaSupportedMinKey,
          DbConstants.aiOutputSchemaSupportedMaxKey,
          DbConstants.instructionSetVersionKey,
          DbConstants.dataModelPlanVersionKey,
        }),
      );

      final logRows = await db.select(db.schemaMigrationsLog).get();
      expect(logRows, isNotEmpty);
      expect(logRows.first.fromVersion, equals(0));
      expect(logRows.first.toVersion, equals(27));

      db.close();
    });

    test('all tables are accessible after creation', () async {
      final db = AppDatabase(NativeDatabase.memory());

      final fileRecords = await db.select(db.localFileRecords).get();
      expect(fileRecords, isEmpty);

      final logRows = await db.select(db.schemaMigrationsLog).get();
      expect(logRows, isNotEmpty);

      final libraryMeta = await db.select(db.libraryMeta).get();
      expect(libraryMeta, isEmpty);

      final exerciseVideos = await db.select(db.exerciseVideos).get();
      expect(exerciseVideos, isEmpty);

      final exerciseAudioCache = await db.select(db.exerciseAudioCache).get();
      expect(exerciseAudioCache, isEmpty);

      db.close();
    });

    test('current to current open is a no-op migration', () async {
      final tempDir = Directory.systemTemp.createTempSync('migration_noop_');
      final dbFile = File(p.join(tempDir.path, 'test.sqlite'));

      final firstDb = AppDatabase(NativeDatabase(dbFile));
      await firstDb.readiness();
      await firstDb.close();

      final secondDb = AppDatabase(NativeDatabase(dbFile));
      await secondDb.readiness();
      final logs = await secondDb.select(secondDb.schemaMigrationsLog).get();
      expect(logs, isNotEmpty);
      await secondDb.close();
      await tempDir.delete(recursive: true);
    });

    test('schema v4 tables accessible via in-memory DB', () async {
      final db = AppDatabase(NativeDatabase.memory());

      await expectLater(db.select(db.libraryMeta).get(), completion(isEmpty));
      await expectLater(
        db.select(db.exerciseVideos).get(),
        completion(isEmpty),
      );
      await expectLater(
        db.select(db.exerciseAudioCache).get(),
        completion(isEmpty),
      );
      await expectLater(db.select(db.userProfile).get(), completion(isEmpty));

      db.close();
    });
  });
}

abstract final class _MigrationFixtures {
  static Future<Map<String, List<Map<String, Object?>>>> sourceRows(
    AppDatabase db,
  ) async {
    final result = <String, List<Map<String, Object?>>>{};
    for (final table in db.allTables) {
      final name = table.actualTableName;
      if (m6Tables.contains(name) || name == 'schema_migrations_log') continue;
      final rows = await db
          .customSelect('SELECT * FROM $name ORDER BY rowid')
          .get();
      result[name] = rows.map((row) => row.data).toList();
    }
    return result;
  }

  // Training fixtures also remove dependent M5 state when simulating v7.
  static const m6Tables = [
    'progress_media_items',
    'progress_media_sessions',
    'progress_measurement_snapshots',
    'progress_media_reminder_settings',
  ];

  static const m4Tables = [
    ...m6Tables,
    'plateau_flags',
    'set_logs',
    'workout_session_exercises',
    'workout_sessions',
    'saved_workout_exercise_sets',
    'saved_workout_exercises',
    'saved_workouts',
    'program_exercise_sets',
    'program_exercises',
    'program_workouts',
    'program_weeks',
    'program_training_blocks',
    'program_template_exercise_sets',
    'program_template_exercises',
    'program_workout_templates',
    'program_revisions',
    'programs',
  ];

  static Future<void> removeV18Columns(AppDatabase db) async {
    for (final table in m6Tables) {
      await db.customStatement('DROP TABLE $table');
    }
    await db.customStatement('DROP TABLE plateau_flags');
    for (final column in [
      'prescribed_rir',
      'prescribed_duration_seconds',
      'prescribed_distance_meters',
    ]) {
      await db.customStatement('ALTER TABLE set_logs DROP COLUMN $column');
    }
    await db.customStatement(
      'ALTER TABLE workout_session_exercises DROP COLUMN logging_type',
    );
  }
}
