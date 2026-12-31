import 'package:aedify/ai/operations/ai_error.dart';
import 'package:dio/dio.dart';

/// Turns HTTP and transport failures into redacted [AiFailure]s.
///
/// Reads status codes and machine-readable error codes only. Provider error
/// messages can repeat the prompt, so they are never read into a result.
class ProviderErrorMapper {
  const ProviderErrorMapper();

  AiFailure fromStatus(int? status, Object? body) =>
      AiFailure(_code(status, _codes(body)));

  AiFailure fromEvent(Object? body) => AiFailure(_code(null, _codes(body)));

  AiFailure fromTransport(DioException error) => AiFailure(switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.connectionError => AiErrorCode.offline,
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => AiErrorCode.timeout,
    DioExceptionType.cancel => AiErrorCode.cancelled,
    DioExceptionType.badCertificate => AiErrorCode.providerUnavailable,
    DioExceptionType.badResponse => _code(error.response?.statusCode, const {}),
    _ => AiErrorCode.offline,
  });

  AiErrorCode _code(int? status, Set<String> codes) {
    bool has(List<String> names) => names.any(codes.contains);

    if (has(['insufficient_quota', 'billing_error', 'billing_not_active'])) {
      return AiErrorCode.quotaExceeded;
    }
    if (has([
      'invalid_api_key',
      'authentication_error',
      'permission_error',
      'api_key_invalid',
      'unauthenticated',
      'permission_denied',
    ])) {
      return AiErrorCode.apiKeyInvalid;
    }
    if (has(['context_length_exceeded', 'request_too_large'])) {
      return AiErrorCode.payloadTooLarge;
    }
    if (has(['content_policy_violation', 'content_filter'])) {
      return AiErrorCode.providerRefusal;
    }
    if (has(['model_not_found', 'not_found_error', 'not_found'])) {
      return AiErrorCode.capabilityBlocked;
    }
    if (has([
      'rate_limit_error',
      'rate_limit_exceeded',
      'resource_exhausted',
    ])) {
      return AiErrorCode.rateLimited;
    }
    if (has(['timeout_error', 'deadline_exceeded'])) return AiErrorCode.timeout;
    if (has(['overloaded_error', 'api_error', 'server_error', 'unavailable'])) {
      return AiErrorCode.providerUnavailable;
    }
    return switch (status) {
      401 || 403 => AiErrorCode.apiKeyInvalid,
      402 => AiErrorCode.quotaExceeded,
      404 => AiErrorCode.capabilityBlocked,
      408 || 504 => AiErrorCode.timeout,
      413 => AiErrorCode.payloadTooLarge,
      429 => AiErrorCode.rateLimited,
      final int value when value >= 500 => AiErrorCode.providerUnavailable,
      _ => AiErrorCode.unknown,
    };
  }

  /// OpenAI `error.code`/`type`, Anthropic `error.type`, and Google
  /// `error.status` plus `details[].reason`, lowercased.
  Set<String> _codes(Object? body) {
    final root = body is List && body.isNotEmpty ? body.first : body;
    final error = root is Map ? root['error'] : null;
    if (error is! Map) return const {};
    final details = error['details'];
    return {
      for (final value in [
        error['code'],
        error['type'],
        error['status'],
        if (details is List)
          for (final item in details)
            if (item is Map) item['reason'],
      ])
        if (value is String) value.toLowerCase(),
    };
  }
}
