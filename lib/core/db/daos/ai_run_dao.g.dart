// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_run_dao.dart';

// ignore_for_file: type=lint
mixin _$AiRunDaoMixin on DatabaseAccessor<AppDatabase> {
  $AiGenerationSnapshotsTable get aiGenerationSnapshots =>
      attachedDatabase.aiGenerationSnapshots;
  $StructuredOutputValidationEventsTable get structuredOutputValidationEvents =>
      attachedDatabase.structuredOutputValidationEvents;
  $AiConsentRecordsTable get aiConsentRecords =>
      attachedDatabase.aiConsentRecords;
  AiRunDaoManager get managers => AiRunDaoManager(this);
}

class AiRunDaoManager {
  final _$AiRunDaoMixin _db;
  AiRunDaoManager(this._db);
  $$AiGenerationSnapshotsTableTableManager get aiGenerationSnapshots =>
      $$AiGenerationSnapshotsTableTableManager(
        _db.attachedDatabase,
        _db.aiGenerationSnapshots,
      );
  $$StructuredOutputValidationEventsTableTableManager
  get structuredOutputValidationEvents =>
      $$StructuredOutputValidationEventsTableTableManager(
        _db.attachedDatabase,
        _db.structuredOutputValidationEvents,
      );
  $$AiConsentRecordsTableTableManager get aiConsentRecords =>
      $$AiConsentRecordsTableTableManager(
        _db.attachedDatabase,
        _db.aiConsentRecords,
      );
}
