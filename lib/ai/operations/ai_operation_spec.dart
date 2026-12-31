import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/prompts/prompt_template.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';

/// What local data a prompt may carry.
enum AiContextPolicy {
  /// Profile, logs and working weights, as routed by section.
  athlete,

  /// Only the text or images the user chose to import. No personal data.
  extractOnly,

  /// Selected media plus goals and units. No full profile, no logs.
  mediaOnly,
}

/// Which bundled reference files an operation may carry.
enum AiReferencePolicy { none, powerbuildingOnly, full }

/// Soft limits for a candidate list.
class AiCandidateLimits {
  const AiCandidateLimits(this.minimum, this.maximum);

  final int minimum;
  final int maximum;
}

/// Everything fixed about one operation.
class AiOperationSpec {
  const AiOperationSpec({
    required this.id,
    required this.sections,
    required this.contextPolicy,
    this.template,
    this.responseTypes = const {},
    this.referencePolicy = AiReferencePolicy.none,
    this.candidateLimits,
    this.requiresCandidates = false,
    this.requiresImages = false,
    this.consents = const {AiConsentType.byokTerms},
    this.repairOperation,
    this.seedsStrengthProgramme = false,
    this.maxOutputTokens = generationOutputTokens,
    this.timeout = generationTimeout,
  });

  static const chatOutputTokens = 4000;
  static const generationOutputTokens = 8000;
  static const maxInputTokens = 30000;
  static const chatTimeout = Duration(seconds: 90);
  static const generationTimeout = Duration(minutes: 5);

  final AiOperationId id;
  final Set<InstructionSection> sections;
  final AiContextPolicy contextPolicy;

  /// Null only for chat, whose user message is what the user typed.
  final PromptTemplate? template;

  /// Accepted response types. Empty means conversational text.
  final Set<AiResponseType> responseTypes;
  final AiReferencePolicy referencePolicy;
  final AiCandidateLimits? candidateLimits;

  /// True when a run without candidates must stop before any call.
  final bool requiresCandidates;
  final bool requiresImages;
  final Set<AiConsentType> consents;

  /// The prompt that repairs this operation's output; null if conversational.
  final AiOperationId? repairOperation;

  /// True when a Build Strength goal needs a strength anchor first.
  final bool seedsStrengthProgramme;
  final int maxOutputTokens;
  final Duration timeout;

  bool get isStructured => responseTypes.isNotEmpty;
}
