import 'dart:convert';
import 'dart:isolate';

import 'package:aedify/core/db/app_database.dart';
import 'package:drift/drift.dart';

/// Builds the "export all data" JSON (FR-9.4).
///
/// Tables are allow-listed: one that is not in [exported] never leaves the
/// app. Keys, AI requests and answers, file locations and media files are not
/// part of the export; progress check-ins appear as details only (FR-12.38).
class AppDataExportService {
  const AppDataExportService(this._db);

  final AppDatabase _db;

  static const format = 'aedify.data_export';
  static const formatVersion = 1;

  static const exported = {
    'user_profile',
    'app_settings',
    'strength_anchors',
    'body_measurements',
    'programs',
    'program_workout_templates',
    'program_template_exercises',
    'program_template_exercise_sets',
    'program_weeks',
    'program_training_blocks',
    'program_workouts',
    'program_exercises',
    'program_exercise_sets',
    'program_revisions',
    'saved_workouts',
    'saved_workout_exercises',
    'saved_workout_exercise_sets',
    'workout_sessions',
    'workout_session_exercises',
    'set_logs',
    'plateau_flags',
    'progress_measurement_snapshots',
    'progress_media_sessions',
    'progress_media_items',
    'progress_media_reminder_settings',
  };

  /// Deliberately left out: secrets, AI internals, downloads and bookkeeping.
  /// [_exercises] exports the user's part of the library separately.
  static const withheld = {
    'exercises',
    'exercise_videos',
    'exercise_audio_cache',
    'library_meta',
    'local_file_records',
    'schema_meta',
    'schema_migrations_log',
    'ai_provider_configs',
    'ai_model_capabilities',
    'ai_generation_snapshots',
    'ai_consent_records',
    'structured_output_validation_events',
    'chat_threads',
    'chat_messages',
  };

  static const _withheldColumns = {
    'local_relative_path',
    'thumbnail_relative_path',
    'demo_media_path',
    'content_hash',
    'ai_generation_snapshot_id',
    'source_dataset_version',
    'source_schema_version',
    'name_normalized',
  };

  Future<Uint8List> build({required DateTime now}) async {
    final document = await _db.transaction(() async {
      final data = <String, Object?>{};
      for (final table in _db.allTables) {
        final name = table.actualTableName;
        if (exported.contains(name)) data[name] = await _rows(table);
      }
      data['exercises'] = await _exercises();
      return {
        'format': format,
        'format_version': formatVersion,
        'exported_at': now.toUtc().toIso8601String(),
        'data': data,
      };
    });
    return _encodeInBackground(document);
  }

  /// Static, so the isolate receives the document and nothing else.
  static Future<Uint8List> _encodeInBackground(Map<String, Object?> document) =>
      Isolate.run(() => _encode(document));

  static Uint8List _encode(Map<String, Object?> document) =>
      utf8.encode(const JsonEncoder.withIndent('  ').convert(document));

  Future<List<Map<String, Object?>>> _rows(TableInfo table) async {
    final rows = await _db
        .customSelect('SELECT * FROM "${table.actualTableName}"')
        .get();
    return [for (final row in rows) _row(table, row)];
  }

  /// Custom exercises in full; library ones only where the user marked them.
  Future<List<Map<String, Object?>>> _exercises() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM exercises WHERE is_custom = 1 OR is_favorite = 1 '
          'OR is_substituted_out = 1 OR user_notes IS NOT NULL',
        )
        .get();
    return [
      for (final row in rows)
        if (row.read<bool>('is_custom'))
          _row(_db.exercises, row)
        else
          {
            'id': row.data['id'],
            'name': row.data['name'],
            'is_custom': false,
            'is_favorite': row.read<bool>('is_favorite'),
            'is_substituted_out': row.read<bool>('is_substituted_out'),
            'user_notes': row.data['user_notes'],
          },
    ];
  }

  Map<String, Object?> _row(TableInfo table, QueryRow row) => {
    for (final MapEntry(key: name, value: column)
        in table.columnsByName.entries)
      if (!_withheldColumns.contains(name))
        name: _value(name, column, row.data[name]),
  };

  Object? _value(String name, GeneratedColumn column, Object? raw) {
    if (raw == null) return null;
    final value = switch (column.type) {
      DriftSqlType.bool => _db.typeMapping.read(DriftSqlType.bool, raw),
      DriftSqlType.dateTime => _db.typeMapping.read(DriftSqlType.dateTime, raw),
      _ => raw,
    };
    if (value is DateTime) return value.toUtc().toIso8601String();
    if (value is double && !value.isFinite) return null;
    if (value is String && name.endsWith('_json')) {
      try {
        return jsonDecode(value);
      } on FormatException {
        return value;
      }
    }
    return value;
  }
}
