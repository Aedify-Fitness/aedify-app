import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_registry.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';

/// Last check before a prompt leaves the device. Fails closed.
class AiPrivacyGuard {
  const AiPrivacyGuard();

  static final _forbidden = <String, RegExp>{
    'api_key': RegExp(
      r'\bsk-[A-Za-z0-9_-]{16,}|\bAIza[A-Za-z0-9_-]{20,}|'
      r'\bBearer\s+[A-Za-z0-9._-]{16,}|ai_provider_api_key:',
    ),
    'local_path': RegExp(
      r'file://|content://|/Users/[^\s/]+/|/var/mobile/|/data/user/\d|'
      r'/data/data/|/storage/emulated/',
    ),
    'database_dump': RegExp(
      r'SQLite format 3|\bCREATE TABLE\b|\bINSERT INTO\b|\bPRAGMA user_version',
    ),
  };

  static const _personalSections = {
    InstructionSection.athleteProfile,
    InstructionSection.workingWeights,
    InstructionSection.liftLog,
  };

  /// [origin] is the operation the user started; for a repair it differs from
  /// the prompt's own operation.
  void check(
    AiPrompt prompt, {
    required AiOperationSpec origin,
    required Set<AiConsentType> consents,
  }) {
    if (!consents.containsAll(origin.consents)) {
      throw const AiFailure(AiErrorCode.consentRequired);
    }
    final isRepair = prompt.operation == origin.repairOperation;
    if (!isRepair && prompt.operation != origin.id) _block('operation');
    if (prompt.contextPolicy != origin.contextPolicy) _block('context_policy');
    if (origin.contextPolicy != AiContextPolicy.athlete &&
        prompt.sections.any(_personalSections.contains)) {
      _block('personal_section');
    }
    final allowsImages = AiOperationRegistry.of(
      prompt.operation,
    ).requiresImages;
    if (prompt.images.isNotEmpty != allowsImages) _block('images');
    if (prompt.images.any(
      (image) => !AiPromptImage.supportedMimeTypes.contains(image.mimeType),
    )) {
      _block('image_type');
    }
    for (final text in [
      prompt.system,
      for (final message in prompt.messages) message.text,
    ]) {
      for (final rule in _forbidden.entries) {
        if (rule.value.hasMatch(text)) _block(rule.key);
      }
    }
  }

  Never _block(String rule) =>
      throw AiFailure(AiErrorCode.privacyGuardBlocked, detail: rule);
}
