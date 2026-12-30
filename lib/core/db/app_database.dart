import 'dart:io';
import 'package:aedify/core/db/tables/ai_tables.dart';
import 'package:aedify/core/db/tables/plateau_flags.dart';
import 'package:aedify/core/db/tables/program_training_blocks.dart';
import 'package:aedify/core/db/tables/progress_media_tables.dart';
import 'package:aedify/shared/constants/db_constants.dart';
import 'package:aedify/shared/domain/profile_strength_lift.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'tables/ai_model_capabilities.dart';
import 'tables/ai_provider_configs.dart';
import 'tables/app_settings.dart';
import 'tables/body_measurements.dart';
import 'tables/exercise_audio_cache.dart';
import 'tables/exercise_videos.dart';
import 'tables/exercises.dart';
import 'tables/library_meta.dart';
import 'tables/local_file_records.dart';
import 'tables/program_exercise_sets.dart';
import 'tables/program_exercises.dart';
import 'tables/program_revisions.dart';
import 'tables/program_template_exercise_sets.dart';
import 'tables/program_template_exercises.dart';
import 'tables/program_weeks.dart';
import 'tables/program_workout_templates.dart';
import 'tables/program_workouts.dart';
import 'tables/programs.dart';
import 'tables/saved_workout_exercise_sets.dart';
import 'tables/saved_workout_exercises.dart';
import 'tables/saved_workouts.dart';
import 'tables/schema_meta.dart';
import 'tables/schema_migrations_log.dart';
import 'tables/set_logs.dart';
import 'tables/strength_anchors.dart';
import 'tables/user_profile.dart';
import 'tables/workout_session_exercises.dart';
import 'tables/workout_sessions.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    SchemaMeta,
    Exercises,
    LocalFileRecords,
    SchemaMigrationsLog,
    LibraryMeta,
    ExerciseVideos,
    ExerciseAudioCache,
    UserProfile,
    StrengthAnchors,
    BodyMeasurements,
    AppSettings,
    AiModelCapabilities,
    AiProviderConfigs,
    Programs,
    ProgramWorkoutTemplates,
    ProgramTemplateExercises,
    ProgramTemplateExerciseSets,
    ProgramWeeks,
    ProgramTrainingBlocks,
    ProgramWorkouts,
    ProgramExercises,
    ProgramExerciseSets,
    SavedWorkouts,
    SavedWorkoutExercises,
    SavedWorkoutExerciseSets,
    WorkoutSessions,
    WorkoutSessionExercises,
    SetLogs,
    ProgramRevisions,
    PlateauFlags,
    ProgressMeasurementSnapshots,
    ProgressMediaSessions,
    ProgressMediaItems,
    ProgressMediaReminderSettings,
    ChatThreads,
    ChatMessages,
    AiGenerationSnapshots,
    StructuredOutputValidationEvents,
    AiConsentRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? AppDatabase._openConnection());

  @override
  int get schemaVersion => 26;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createProgressMediaIndexes();
      await _createAiIndexes();
      await _seedSchemaMeta(m);
      await _logMigration(m, fromVersion: 0, toVersion: schemaVersion);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(localFileRecords);
        await m.createTable(schemaMigrationsLog);
        await _seedSchemaMeta(m);
      }
      if (from < 3) {
        await m.createTable(libraryMeta);
        await m.createTable(exerciseVideos);
        await m.createTable(exerciseAudioCache);
        await _addExerciseColumns(m);
      }
      if (from < 4) {
        await m.createTable(userProfile);
      }
      if (from < 5) {
        await m.createTable(strengthAnchors);
        await m.createTable(bodyMeasurements);
        await m.createTable(appSettings);
      }
      if (from < 6) {
        await m.createTable(aiProviderConfigs);
      }
      if (from < 7) {
        await m.createTable(aiModelCapabilities);
      }
      if (from < 8) {
        await m.createTable(programs);
        await m.createTable(savedWorkouts);
        await m.createTable(programWorkoutTemplates);
        await m.createTable(programTemplateExercises);
        await m.createTable(programTemplateExerciseSets);
        await m.createTable(programWeeks);
        await m.createTable(programWorkouts);
        await m.createTable(programExercises);
        await m.createTable(programExerciseSets);
        await m.createTable(savedWorkoutExercises);
        await m.createTable(savedWorkoutExerciseSets);
        await m.createTable(workoutSessions);
        await m.createTable(workoutSessionExercises);
        await m.createTable(setLogs);
        await m.createTable(programRevisions);
      }
      if (from >= 8 && from < 9) {
        await customStatement(
          'ALTER TABLE saved_workouts '
          'ADD COLUMN rest_between_exercises_seconds INTEGER',
        );
        await customStatement(
          'ALTER TABLE saved_workout_exercises '
          'ADD COLUMN rest_between_exercises_seconds INTEGER',
        );
        await customStatement(
          'ALTER TABLE program_workout_templates '
          'ADD COLUMN rest_between_exercises_seconds INTEGER',
        );
        await customStatement(
          'ALTER TABLE program_template_exercises '
          'ADD COLUMN rest_between_exercises_seconds INTEGER',
        );
      }
      if (from >= 8 && from < 10) {
        await m.addColumn(setLogs, setLogs.restSeconds);
        await m.addColumn(
          workoutSessionExercises,
          workoutSessionExercises.restBetweenExercisesSeconds,
        );
      }
      if (from >= 8 && from < 11) {
        await customStatement(
          'ALTER TABLE saved_workouts ADD COLUMN deleted_at TEXT NULL',
        );
      }
      if (from >= 8 && from < 12) {
        await customStatement(
          'ALTER TABLE set_logs ADD COLUMN prescribed_reps_exact INTEGER',
        );
      }
      if (from < 13) {
        await m.addColumn(exercises, exercises.loggingType);
        await customStatement('''
          UPDATE exercises
          SET logging_type =
            CASE modality
              WHEN 'strength' THEN
                CASE
                  WHEN equipment IN (
                    'bodyweight', 'bands', 'pull_up_bar',
                    'bosu_ball', 'medicine_ball', 'trx', 'vitruvian'
                  ) THEN 'repsOnly'
                  ELSE 'repsWeight'
                END
              WHEN 'flexibility' THEN
                CASE
                  WHEN force = 'hold' THEN 'duration'
                  ELSE 'repsOnly'
                END
              WHEN 'cardio' THEN 'duration'
              WHEN 'recovery' THEN 'duration'
            END
          WHERE logging_type IS NULL
        ''');
      }
      if (from >= 8 && from < 14) {
        await m.addColumn(
          savedWorkoutExercises,
          savedWorkoutExercises.loggingType,
        );
      }
      if (from < 15) {
        await m.createTable(programTrainingBlocks);
      }
      if (from >= 15 && from < 16) {
        await m.addColumn(
          programTrainingBlocks,
          programTrainingBlocks.trainingDaysJson,
        );
      }
      if (from >= 8 && from < 17) {
        await m.addColumn(
          programWorkoutTemplates,
          programWorkoutTemplates.goalTagsJson,
        );
      }
      if (from >= 8 && from < 18) {
        await m.addColumn(setLogs, setLogs.prescribedRir);
        await m.addColumn(setLogs, setLogs.prescribedDurationSeconds);
        await m.addColumn(setLogs, setLogs.prescribedDistanceMeters);
        await m.addColumn(
          workoutSessionExercises,
          workoutSessionExercises.loggingType,
        );
      }
      if (from < 19) {
        await m.createTable(plateauFlags);
      }
      if (from < 20) {
        await m.createTable(progressMeasurementSnapshots);
        await m.createTable(progressMediaSessions);
        await m.createTable(progressMediaItems);
        await m.createTable(progressMediaReminderSettings);
        await _createProgressMediaIndexes();
      }
      if (from < 21) {
        final columns = (await customSelect(
          'PRAGMA table_info(body_measurements)',
        ).get()).map((row) => row.read<String>('name')).toSet();
        if (!columns.contains('body_fat_percent')) {
          await m.addColumn(bodyMeasurements, bodyMeasurements.bodyFatPercent);
        }
        if (!columns.contains('neck_cm')) {
          await m.addColumn(bodyMeasurements, bodyMeasurements.neckCm);
        }
      }
      if (from < 22) {
        for (final lift in ProfileStrengthLift.values) {
          await customStatement(
            'UPDATE strength_anchors SET exercise_id = ? '
            'WHERE id = ? AND exercise_id = ? '
            "AND anchor_type = 'known_1rm' AND source = 'user_entered' "
            'AND source_set_log_id IS NULL',
            [lift.exerciseId, lift.anchorId, lift.legacyExerciseId],
          );
        }
      }
      if (from < 23) {
        final columns = (await customSelect(
          'PRAGMA table_info(saved_workouts)',
        ).get()).map((row) => row.read<String>('name')).toSet();
        if (!columns.contains('is_favorite')) {
          await m.addColumn(savedWorkouts, savedWorkouts.isFavorite);
        }
      }
      if (from < 24) {
        final columns = (await customSelect(
          'PRAGMA table_info(exercises)',
        ).get()).map((row) => row.read<String>('name')).toSet();
        if (!columns.contains('secondary_muscles_json')) {
          await m.addColumn(exercises, exercises.secondaryMusclesJson);
        }
        if (!columns.contains('is_unilateral')) {
          await m.addColumn(exercises, exercises.isUnilateral);
        }
        if (!columns.contains('demo_media_path')) {
          await m.addColumn(exercises, exercises.demoMediaPath);
        }
        if (!columns.contains('demo_media_type')) {
          await m.addColumn(exercises, exercises.demoMediaType);
        }
      }
      if (from < 25) {
        final columns = (await customSelect(
          'PRAGMA table_info(progress_media_reminder_settings)',
        ).get()).map((row) => row.read<String>('name')).toSet();
        if (!columns.contains('remind_at_minutes')) {
          await m.addColumn(
            progressMediaReminderSettings,
            progressMediaReminderSettings.remindAtMinutes,
          );
        }
      }
      if (from < 26) {
        await m.createTable(chatThreads);
        await m.createTable(chatMessages);
        await m.createTable(aiGenerationSnapshots);
        await m.createTable(structuredOutputValidationEvents);
        await m.createTable(aiConsentRecords);
        await _createAiIndexes();
      }
      if (from < to) {
        await _logMigration(m, fromVersion: from, toVersion: to);
      }
    },
  );

  Future<void> _createAiIndexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS chat_messages_thread
      ON chat_messages (thread_id, created_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS structured_output_events_snapshot
      ON structured_output_validation_events (ai_generation_snapshot_id)
    ''');
  }

  Future<void> _createProgressMediaIndexes() async {
    await customStatement('''
      CREATE UNIQUE INDEX progress_media_active_baseline
      ON progress_media_sessions (is_baseline)
      WHERE is_baseline = 1 AND deleted_at IS NULL
    ''');
    await customStatement('''
      CREATE INDEX progress_media_timeline
      ON progress_media_sessions (captured_at DESC, id)
      WHERE deleted_at IS NULL
    ''');
    await customStatement('''
      CREATE INDEX progress_media_session_items
      ON progress_media_items (session_id)
    ''');
  }

  Future<void> _addExerciseColumns(Migrator m) async {
    await m.addColumn(exercises, exercises.isCustom);
    await m.addColumn(exercises, exercises.customExerciseUuid);
    await m.addColumn(exercises, exercises.sourceDatasetVersion);
    await m.addColumn(exercises, exercises.sourceSchemaVersion);
    await customStatement(
      'ALTER TABLE exercises ADD COLUMN name_normalized TEXT NOT NULL DEFAULT \'\'',
    );
    await customStatement(
      'ALTER TABLE exercises ADD COLUMN primary_muscles_json TEXT NOT NULL DEFAULT \'[]\'',
    );
    await customStatement(
      'ALTER TABLE exercises ADD COLUMN muscle_groups_json TEXT NOT NULL DEFAULT \'[]\'',
    );
    await customStatement(
      'ALTER TABLE exercises ADD COLUMN grips_json TEXT NOT NULL DEFAULT \'[]\'',
    );
    await customStatement(
      'ALTER TABLE exercises ADD COLUMN steps_json TEXT NOT NULL DEFAULT \'[]\'',
    );
    await m.addColumn(exercises, exercises.isSubstitutedOut);
    await m.addColumn(exercises, exercises.userNotes);
    await m.addColumn(exercises, exercises.importedFromShare);
    await m.addColumn(exercises, exercises.originalShareKey);
    await customStatement(
      'ALTER TABLE exercises ADD COLUMN created_at TEXT NOT NULL DEFAULT \'2024-01-01T00:00:00.000\'',
    );
    await customStatement(
      'ALTER TABLE exercises ADD COLUMN updated_at TEXT NOT NULL DEFAULT \'2024-01-01T00:00:00.000\'',
    );
    await m.addColumn(exercises, exercises.deletedAt);
  }

  Future<void> _seedSchemaMeta(Migrator m) async {
    final seedRows = <String, String>{
      DbConstants.driftSchemaVersionKey: DbConstants.initialDriftSchemaVersion,
      DbConstants.firebaseExerciseSupportedSchemaMinKey:
          DbConstants.defaultFirebaseExerciseSupportedSchemaMin,
      DbConstants.firebaseExerciseSupportedSchemaMaxKey:
          DbConstants.defaultFirebaseExerciseSupportedSchemaMax,
      DbConstants.lastSuccessfulExerciseLibraryVersionKey:
          DbConstants.defaultExerciseLibraryVersion,
      DbConstants.shareSchemaSupportedVersionKey:
          DbConstants.defaultShareSchemaSupportedVersion,
      DbConstants.aiOutputSchemaSupportedMinKey:
          DbConstants.defaultAiOutputSchemaSupportedMin,
      DbConstants.aiOutputSchemaSupportedMaxKey:
          DbConstants.defaultAiOutputSchemaSupportedMax,
      DbConstants.instructionSetVersionKey:
          DbConstants.defaultInstructionSetVersion,
      DbConstants.dataModelPlanVersionKey:
          DbConstants.defaultDataModelPlanVersion,
    };
    for (final entry in seedRows.entries) {
      await into(schemaMeta).insertOnConflictUpdate(
        SchemaMetaCompanion.insert(key: entry.key, value: entry.value),
      );
    }
  }

  Future<void> _logMigration(
    Migrator m, {
    required int fromVersion,
    required int toVersion,
  }) async {
    await into(schemaMigrationsLog).insert(
      SchemaMigrationsLogCompanion.insert(
        fromVersion: fromVersion,
        toVersion: toVersion,
        appliedAt: DateTime.now(),
      ),
    );
  }

  Future<T> inTransaction<T>(Future<T> Function() action) async {
    return await transaction(action);
  }

  Future<void> readiness() async {
    await customSelect('SELECT 1').get();
  }

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, DbConstants.databaseFileName));
      return NativeDatabase(file);
    });
  }
}
