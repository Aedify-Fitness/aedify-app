import 'package:aedify/shared/constants/app_error_strings.dart';

/// What the user can do about an [AiErrorCode].
enum AiErrorAction { none, openAiSettings, retry, editRequest, giveConsent }

/// Normalized AI failures. Provider text never crosses this boundary.
enum AiErrorCode {
  providerNotConfigured(
    'provider_not_configured',
    AppErrorStrings.aiProviderNotConfigured,
    action: AiErrorAction.openAiSettings,
  ),
  apiKeyMissing(
    'api_key_missing',
    AppErrorStrings.aiKeyMissing,
    action: AiErrorAction.openAiSettings,
  ),
  apiKeyInvalid(
    'api_key_invalid',
    AppErrorStrings.aiKeyInvalid,
    action: AiErrorAction.openAiSettings,
  ),
  capabilityBlocked(
    'capability_blocked',
    AppErrorStrings.aiCapabilityBlocked,
    action: AiErrorAction.openAiSettings,
  ),
  offline(
    'offline',
    AppErrorStrings.aiOffline,
    isRetryable: true,
    action: AiErrorAction.retry,
  ),
  timeout(
    'timeout',
    AppErrorStrings.aiTimeout,
    isRetryable: true,
    action: AiErrorAction.retry,
  ),
  cancelled(
    'cancelled',
    AppErrorStrings.aiCancelled,
    isRetryable: true,
    action: AiErrorAction.retry,
  ),
  rateLimited(
    'rate_limited',
    AppErrorStrings.aiRateLimited,
    isRetryable: true,
    action: AiErrorAction.retry,
  ),
  quotaExceeded(
    'quota_exceeded',
    AppErrorStrings.aiQuotaExceeded,
    action: AiErrorAction.openAiSettings,
  ),
  providerUnavailable(
    'provider_unavailable',
    AppErrorStrings.aiProviderUnavailable,
    isRetryable: true,
    action: AiErrorAction.retry,
  ),
  providerRefusal(
    'provider_refusal',
    AppErrorStrings.aiProviderRefusal,
    action: AiErrorAction.editRequest,
  ),
  invalidResponse(
    'invalid_response',
    AppErrorStrings.aiInvalidResponse,
    isRetryable: true,
    action: AiErrorAction.retry,
  ),
  schemaValidationFailed(
    'schema_validation_failed',
    AppErrorStrings.aiValidationFailed,
    isRetryable: true,
    isRepairable: true,
    action: AiErrorAction.retry,
  ),
  repairFailed(
    'repair_failed',
    AppErrorStrings.aiRepairFailed,
    isRetryable: true,
    isRepairable: true,
    action: AiErrorAction.retry,
  ),
  privacyGuardBlocked(
    'privacy_guard_blocked',
    AppErrorStrings.aiPrivacyBlocked,
    action: AiErrorAction.editRequest,
  ),
  consentRequired(
    'consent_required',
    AppErrorStrings.aiConsentRequired,
    action: AiErrorAction.giveConsent,
  ),
  payloadTooLarge(
    'payload_too_large',
    AppErrorStrings.aiPayloadTooLarge,
    action: AiErrorAction.editRequest,
  ),
  unsupportedSchemaVersion(
    'unsupported_schema_version',
    AppErrorStrings.aiUnsupportedSchema,
    action: AiErrorAction.retry,
  ),
  unknown(
    'unknown',
    AppErrorStrings.aiUnknown,
    isRetryable: true,
    action: AiErrorAction.retry,
  );

  const AiErrorCode(
    this.code,
    this.message, {
    this.isRetryable = false,
    this.isRepairable = false,
    this.action = AiErrorAction.none,
  });

  /// Redacted code, safe for logs, Drift and Crashlytics.
  final String code;
  final String message;

  /// Whether the user may start the call again. The app never retries by
  /// itself, because every call costs the user money.
  final bool isRetryable;
  final bool isRepairable;
  final AiErrorAction action;
}

/// The only exception AI code throws. Holds a code, never a payload.
class AiFailure implements Exception {
  const AiFailure(this.code, {this.detail});

  final AiErrorCode code;

  /// Static developer hint such as a placeholder name. Never user content.
  final String? detail;

  @override
  String toString() => 'AiFailure(${code.code})';
}
