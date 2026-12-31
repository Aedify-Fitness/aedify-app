import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// Picks at most three reference files, best first (PRD §9.4).
class ReferenceSelectionPolicy {
  const ReferenceSelectionPolicy();

  static const maxFiles = 3;

  static const _powerbuildingOperations = {
    AiOperationId.dailyWorkout,
    AiOperationId.programmeGeneral,
    AiOperationId.deloadWeek,
    AiOperationId.plateauPlan,
    AiOperationId.chat,
    AiOperationId.chatSaveProgramme,
  };
  static const _powerbuildingPhrases = [
    'powerbuilding',
    'strength + hypertrophy',
    'strength and hypertrophy',
    'strength and size',
    'size and strength',
    'powerlifting and bodybuilding',
    'powerlifting/bodybuilding',
  ];
  static const _excludingPhrases = [
    'injury',
    'injured',
    'pain',
    'rehab',
    'medical',
    'doctor',
    'surgery',
    'fat loss',
    'lose weight',
    'weight loss',
    'mobility',
    'stretching',
  ];

  List<ReferenceFile> select({
    required AiOperationSpec spec,
    required bool isBeginner,
    required Set<GoalTag> goals,
    String requestText = '',
    bool isPrimaryLiftPlateau = false,
    Set<ReferenceFile> excluded = const {},
  }) {
    if (spec.referencePolicy == AiReferencePolicy.none) return const [];
    final text = requestText.toLowerCase();
    final powerbuilding = _allowsPowerbuilding(
      spec.id,
      isBeginner: isBeginner,
      goals: goals,
      text: text,
      isPrimaryLiftPlateau: isPrimaryLiftPlateau,
    );
    if (spec.referencePolicy == AiReferencePolicy.powerbuildingOnly) {
      return powerbuilding && !excluded.contains(ReferenceFile.powerbuilding)
          ? const [ReferenceFile.powerbuilding]
          : const [];
    }

    final mandatory = _mandatory(spec.id);
    final scores = <ReferenceFile, int>{};
    for (final file in ReferenceFile.values) {
      if (file == ReferenceFile.powerbuilding) continue;
      final score = file.keywords.where((word) => _contains(text, word)).length;
      if (score > 0 || mandatory.contains(file)) scores[file] = score;
    }
    final ranked = scores.keys.toList()
      ..sort((a, b) {
        final byMandatory = (mandatory.contains(b) ? 1 : 0).compareTo(
          mandatory.contains(a) ? 1 : 0,
        );
        if (byMandatory != 0) return byMandatory;
        final byScore = scores[b]!.compareTo(scores[a]!);
        return byScore != 0 ? byScore : a.index.compareTo(b.index);
      });
    // Mandatory for eligible athletes, so it ranks right after the others.
    if (powerbuilding) {
      ranked.insert(
        mandatory.length.clamp(0, ranked.length),
        ReferenceFile.powerbuilding,
      );
    }
    // The user's choice in Settings wins, even over a mandatory file.
    ranked.removeWhere(excluded.contains);
    if (ranked.isEmpty) {
      return excluded.contains(ReferenceFile.overview)
          ? const []
          : const [ReferenceFile.overview];
    }
    return ranked.take(maxFiles).toList(growable: false);
  }

  Set<ReferenceFile> _mandatory(AiOperationId id) => switch (id) {
    AiOperationId.programmeBeginnerChoice ||
    AiOperationId.programmeBeginnerPathA ||
    AiOperationId.programmeBeginnerPathB => const {
      ReferenceFile.programming,
      ReferenceFile.gettingStarted,
    },
    AiOperationId.programmeGeneral ||
    AiOperationId.plateauPlan => const {ReferenceFile.programming},
    _ => const {},
  };

  bool _allowsPowerbuilding(
    AiOperationId id, {
    required bool isBeginner,
    required Set<GoalTag> goals,
    required String text,
    required bool isPrimaryLiftPlateau,
  }) {
    if (isBeginner || !_powerbuildingOperations.contains(id)) return false;
    if (_powerbuildingPhrases.any(text.contains)) return true;
    if (_excludingPhrases.any((phrase) => _contains(text, phrase))) {
      return false;
    }
    if (id == AiOperationId.plateauPlan && isPrimaryLiftPlateau) return true;
    final hybrid =
        goals.contains(GoalTag.increaseStrength) &&
        goals.contains(GoalTag.buildMuscle);
    if (id != AiOperationId.chat) return hybrid;
    // Chat only needs it when the message is about both qualities.
    return hybrid &&
        _contains(text, 'strength') &&
        (_contains(text, 'hypertrophy') || _contains(text, 'muscle'));
  }

  static bool _contains(String text, String phrase) => RegExp(
    '(^|[^a-z0-9])${RegExp.escape(phrase)}(\$|[^a-z0-9])',
  ).hasMatch(text);
}
