import 'package:drift/drift.dart';

/// Local AI chat threads. Never exported.
class ChatThreads extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('ai_trainer'))();
  TextColumn get activeProviderConfigId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get archivedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local AI chat messages. Never exported and never sent to Crashlytics.
class ChatMessages extends Table {
  TextColumn get id => text()();
  TextColumn get threadId => text()();
  TextColumn get role => text()();
  TextColumn get content => text()();
  TextColumn get contentFormat => text().withDefault(const Constant('text'))();
  TextColumn get relatedAiGenerationSnapshotId => text().nullable()();
  TextColumn get savedEntityType => text().nullable()();
  TextColumn get savedEntityId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// What an AI run did, without its prompt, answer or candidate list.
class AiGenerationSnapshots extends Table {
  TextColumn get id => text()();
  TextColumn get operationCategory => text()();
  TextColumn get operationSubtype => text().nullable()();
  TextColumn get sourceEntityType => text().nullable()();
  TextColumn get sourceEntityId => text().nullable()();
  TextColumn get providerName => text().nullable()();
  TextColumn get modelName => text().nullable()();
  TextColumn get providerConfigId => text().nullable()();
  TextColumn get instructionSetVersion => text().nullable()();
  TextColumn get promptTemplateVersion => text().nullable()();
  IntColumn get aiOutputSchemaVersion => integer().nullable()();
  TextColumn get referenceFilesUsedJson => text().nullable()();
  IntColumn get candidateCount => integer().nullable()();
  TextColumn get inputSummaryJson => text().nullable()();
  TextColumn get outputSummaryJson => text().nullable()();
  TextColumn get status => text()();
  TextColumn get validationStatus => text().nullable()();
  IntColumn get repairAttemptCount =>
      integer().withDefault(const Constant(0))();
  TextColumn get validationErrorsJson => text().nullable()();
  IntColumn get tokenUsagePrompt => integer().nullable()();
  IntColumn get tokenUsageCompletion => integer().nullable()();
  IntColumn get estimatedCostMinorUnits => integer().nullable()();
  IntColumn get latencyMs => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Result codes of each local check. Invalid JSON is never stored.
class StructuredOutputValidationEvents extends Table {
  TextColumn get id => text()();
  TextColumn get aiGenerationSnapshotId => text()();
  TextColumn get entityType => text().nullable()();
  TextColumn get entityRef => text().nullable()();
  TextColumn get expectedResponseType => text()();
  IntColumn get schemaVersion => integer()();
  BoolColumn get validationPassed => boolean()();
  TextColumn get errorCodesJson => text().withDefault(const Constant('[]'))();
  TextColumn get redactedErrorSummary => text().nullable()();
  BoolColumn get repairTriggered =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// AI consents the user gave. Holds no source content.
class AiConsentRecords extends Table {
  TextColumn get id => text()();
  TextColumn get consentType => text()();
  TextColumn get operationId => text()();
  TextColumn get providerId => text()();
  TextColumn get modelId => text()();
  DateTimeColumn get acceptedAt => dateTime()();
  TextColumn get sourceEntityId => text().nullable()();
  TextColumn get mediaSessionIdsJson => text().nullable()();
  TextColumn get summaryText => text()();
  DateTimeColumn get revokedOrExpiredAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
