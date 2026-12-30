import 'dart:typed_data';

import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';

enum AiMessageRole { user, assistant }

class AiPromptMessage {
  const AiPromptMessage(this.role, this.text);

  const AiPromptMessage.user(this.text) : role = AiMessageRole.user;

  final AiMessageRole role;
  final String text;
}

/// An image the user chose to send. Bytes live in memory only.
class AiPromptImage {
  const AiPromptImage({required this.bytes, required this.mimeType});

  static const supportedMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

  final Uint8List bytes;
  final String mimeType;
}

/// One assembled request. Never logged, never stored.
class AiPrompt {
  const AiPrompt({
    required this.operation,
    required this.contextPolicy,
    required this.system,
    required this.messages,
    required this.images,
    required this.responseTypes,
    required this.sections,
    required this.references,
    required this.candidateIds,
    required this.estimatedInputTokens,
    required this.maxOutputTokens,
    required this.timeout,
    this.trimmedMessageCount = 0,
  });

  final AiOperationId operation;
  final AiContextPolicy contextPolicy;
  final String system;
  final List<AiPromptMessage> messages;
  final List<AiPromptImage> images;
  final Set<AiResponseType> responseTypes;
  final List<InstructionSection> sections;
  final List<ReferenceFile> references;
  final Set<int> candidateIds;
  final int estimatedInputTokens;
  final int maxOutputTokens;
  final Duration timeout;
  final int trimmedMessageCount;

  bool get isStructured => responseTypes.isNotEmpty;

  @override
  String toString() => 'AiPrompt(${operation.key})';
}
