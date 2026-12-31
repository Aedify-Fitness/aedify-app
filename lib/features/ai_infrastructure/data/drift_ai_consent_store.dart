import 'dart:convert';

import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/runner/ai_run_recorder.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/ai_run_dao.dart';
import 'package:aedify/features/ai_infrastructure/domain/ai_consent_copy.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

class DriftAiConsentStore implements AiConsentStore {
  DriftAiConsentStore(this._dao, {DateTime Function() now = DateTime.now})
    : _now = now;

  final AiRunDao _dao;
  final DateTime Function() _now;

  @override
  Future<Set<AiConsentType>> standing(AiProviderTarget target) async => {
    for (final type in AiConsentType.values)
      if (!type.isPerOperation &&
          await _dao.hasActiveConsent(
            type: type.code,
            providerId: target.provider.dbValue,
          ))
        type,
  };

  @override
  Future<void> record({
    required Set<AiConsentType> types,
    required AiOperationId operation,
    required AiProviderTarget target,
    String? sourceEntityId,
    List<String> mediaSessionIds = const [],
  }) => _dao.insertConsents([
    for (final type in types)
      AiConsentRecordsCompanion.insert(
        id: const Uuid().v4(),
        consentType: type.code,
        operationId: operation.key,
        providerId: target.provider.dbValue,
        modelId: target.model,
        acceptedAt: _now(),
        sourceEntityId: Value(sourceEntityId),
        mediaSessionIdsJson: Value(
          mediaSessionIds.isEmpty ? null : jsonEncode(mediaSessionIds),
        ),
        summaryText: AiConsentCopy.summary(type),
      ),
  ]);
}
