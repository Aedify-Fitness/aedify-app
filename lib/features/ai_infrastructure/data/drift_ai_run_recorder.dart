import 'dart:convert';

import 'package:aedify/ai/instruction_set/instruction_set_version.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/runner/ai_run_recorder.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/ai/schemas/ai_schemas.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/ai_run_dao.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// Writes traceability rows: names, versions, counts and codes only.
class DriftAiRunRecorder implements AiRunRecorder {
  DriftAiRunRecorder(this._dao, {DateTime Function() now = DateTime.now})
    : _now = now;

  static const _centsPerDollar = 100;

  final AiRunDao _dao;
  final DateTime Function() _now;

  @override
  Future<String> start(
    AiPreparedOperation operation,
    Map<String, Object> candidateDiagnostics,
  ) async {
    final id = const Uuid().v4();
    final now = _now();
    final request = operation.request;
    final prompt = operation.prompt;
    await _dao.insertSnapshot(
      AiGenerationSnapshotsCompanion.insert(
        id: id,
        operationCategory: request.id.category,
        operationSubtype: Value(request.id.subtype),
        sourceEntityType: Value(request.sourceEntityType),
        sourceEntityId: Value(request.sourceEntityId),
        providerName: Value(operation.target.provider.dbValue),
        modelName: Value(operation.target.model),
        providerConfigId: Value(operation.target.configId),
        instructionSetVersion: const Value(InstructionSetVersion.current),
        promptTemplateVersion: const Value(InstructionSetVersion.current),
        aiOutputSchemaVersion: Value(
          prompt.isStructured ? AiSchemas.version : null,
        ),
        referenceFilesUsedJson: Value(
          jsonEncode([for (final file in prompt.references) file.fileName]),
        ),
        candidateCount: Value(prompt.candidateIds.length),
        inputSummaryJson: Value(
          jsonEncode({
            'estimated_input_tokens': prompt.estimatedInputTokens,
            'image_count': prompt.images.length,
            'trimmed_message_count': prompt.trimmedMessageCount,
            ...candidateDiagnostics,
          }),
        ),
        status: AiSnapshotStatus.started.code,
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  @override
  Future<void> finish(String snapshotId, AiRunSummary summary) {
    final cost = summary.costUsd;
    return _dao.updateSnapshot(
      snapshotId,
      AiGenerationSnapshotsCompanion(
        status: Value(summary.status.code),
        validationStatus: Value(summary.validation?.code),
        repairAttemptCount: Value(summary.repairAttempts),
        validationErrorsJson: Value(
          summary.issueCodes.isEmpty ? null : jsonEncode(summary.issueCodes),
        ),
        outputSummaryJson: Value(
          summary.errorCode == null
              ? null
              : jsonEncode({'error_code': summary.errorCode}),
        ),
        tokenUsagePrompt: Value(summary.inputTokens),
        tokenUsageCompletion: Value(summary.outputTokens),
        estimatedCostMinorUnits: Value(
          cost == null ? null : (cost * _centsPerDollar).ceil(),
        ),
        latencyMs: Value(summary.latency?.inMilliseconds),
        updatedAt: Value(_now()),
      ),
    );
  }

  @override
  Future<void> validation({
    required String snapshotId,
    required Set<AiResponseType> expectedTypes,
    required bool isPassed,
    required List<String> codes,
    required bool triggersRepair,
  }) => _dao.insertValidationEvent(
    StructuredOutputValidationEventsCompanion.insert(
      id: const Uuid().v4(),
      aiGenerationSnapshotId: snapshotId,
      expectedResponseType: expectedTypes.map((type) => type.code).join('|'),
      schemaVersion: AiSchemas.version,
      validationPassed: isPassed,
      errorCodesJson: Value(jsonEncode(codes)),
      repairTriggered: Value(triggersRepair),
      createdAt: _now(),
    ),
  );
}
