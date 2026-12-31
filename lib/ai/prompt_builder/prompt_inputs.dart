import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// Local facts for one prompt, already limited to what the operation needs.
class PromptInputs {
  const PromptInputs({
    this.values = const {},
    this.userMessage,
    this.history = const [],
    this.images = const [],
    this.candidates = const [],
    this.goals = const {},
    this.isBeginner = false,
    this.isPrimaryLiftPlateau = false,
    this.excludedReferences = const {},
  });

  /// Placeholder values by name, such as `request.focus`.
  final Map<String, String?> values;

  /// What the user typed. Chat only.
  final String? userMessage;

  /// Earlier chat messages, oldest first.
  final List<AiPromptMessage> history;
  final List<AiPromptImage> images;
  final List<AiCandidate> candidates;
  final Set<GoalTag> goals;
  final bool isBeginner;
  final bool isPrimaryLiftPlateau;

  /// Reference files the user switched off in Settings.
  final Set<ReferenceFile> excludedReferences;

  /// The user's own words, used to pick reference files.
  String get requestText => [
    userMessage,
    if (history.isNotEmpty) history.last.text,
    for (final name in const [
      'request.focus',
      'request.session_intent',
      'request.context_note',
      'request.periodisation_model',
      'chat.relevant_excerpt',
    ])
      values[name],
  ].nonNulls.join(' ');
}

/// What a repair prompt needs. Held in memory for one attempt.
class RepairInputs {
  const RepairInputs({
    required this.expectedTypes,
    required this.errorsJson,
    required this.invalidJson,
    required this.candidates,
    required this.isBeginner,
  });

  final Set<AiResponseType> expectedTypes;
  final String errorsJson;
  final String invalidJson;
  final List<AiCandidate> candidates;
  final bool isBeginner;
}
