import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/tables/ai_tables.dart';
import 'package:drift/drift.dart';

part 'ai_run_dao.g.dart';

@DriftAccessor(
  tables: [
    AiGenerationSnapshots,
    StructuredOutputValidationEvents,
    AiConsentRecords,
  ],
)
class AiRunDao extends DatabaseAccessor<AppDatabase> with _$AiRunDaoMixin {
  AiRunDao(super.db);

  Future<void> insertSnapshot(AiGenerationSnapshotsCompanion entry) =>
      into(aiGenerationSnapshots).insert(entry);

  Future<void> updateSnapshot(
    String id,
    AiGenerationSnapshotsCompanion entry,
  ) => (update(
    aiGenerationSnapshots,
  )..where((t) => t.id.equals(id))).write(entry);

  Future<AiGenerationSnapshot?> getSnapshot(String id) => (select(
    aiGenerationSnapshots,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<AiGenerationSnapshot>> getSnapshots() => (select(
    aiGenerationSnapshots,
  )..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();

  Future<void> insertValidationEvent(
    StructuredOutputValidationEventsCompanion entry,
  ) => into(structuredOutputValidationEvents).insert(entry);

  Future<List<StructuredOutputValidationEvent>> getValidationEvents(
    String snapshotId,
  ) =>
      (select(structuredOutputValidationEvents)
            ..where((t) => t.aiGenerationSnapshotId.equals(snapshotId))
            ..orderBy([
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.rowId),
            ]))
          .get();

  Future<void> insertConsents(List<AiConsentRecordsCompanion> entries) =>
      batch((b) => b.insertAll(aiConsentRecords, entries));

  Future<List<AiConsentRecord>> getConsents() => select(aiConsentRecords).get();

  /// Consents for one provider and type that were not revoked.
  Future<bool> hasActiveConsent({
    required String type,
    required String providerId,
  }) async {
    final rows =
        await (select(aiConsentRecords)
              ..where(
                (t) =>
                    t.consentType.equals(type) &
                    t.providerId.equals(providerId) &
                    t.revokedOrExpiredAt.isNull(),
              )
              ..limit(1))
            .get();
    return rows.isNotEmpty;
  }
}
