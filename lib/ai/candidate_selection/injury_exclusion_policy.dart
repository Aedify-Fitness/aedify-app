import 'package:aedify/ai/candidate_selection/ai_candidate.dart';

/// Turns injury notes into hard exercise exclusions, on the device.
///
/// It knows common body areas only. The full note still reaches the prompt, so
/// anything not recognised here is handled by the instruction set's rules.
class InjuryExclusionPolicy {
  const InjuryExclusionPolicy();

  static const _rules = <_InjuryRule>[
    _InjuryRule(
      ['shoulder', 'rotator', 'labrum'],
      groups: {'Shoulders'},
      terms: [
        'overhead',
        'dip',
        'snatch',
        'jerk',
        'handstand',
        'behind the neck',
      ],
    ),
    _InjuryRule(
      ['knee', 'patella', 'acl', 'meniscus'],
      terms: [
        'squat',
        'lunge',
        'leg extension',
        'leg press',
        'jump',
        'step up',
        'pistol',
      ],
    ),
    _InjuryRule(
      ['back', 'spine', 'spinal', 'disc', 'sciatica', 'lumbar'],
      terms: [
        'deadlift',
        'good morning',
        'bent over',
        'barbell squat',
        'hyperextension',
        'back extension',
        'clean',
        'snatch',
        'swing',
      ],
    ),
    _InjuryRule(
      ['wrist', 'carpal'],
      groups: {'Forearms'},
      terms: ['wrist', 'front squat', 'clean', 'snatch', 'handstand'],
    ),
    _InjuryRule(
      ['elbow'],
      groups: {'Forearms'},
      terms: ['skull', 'tricep', 'dip', 'close grip', 'curl', 'chin up'],
    ),
    _InjuryRule(
      ['hip', 'hips'],
      terms: ['hip', 'sumo', 'lunge', 'squat', 'step up', 'split'],
    ),
    _InjuryRule(
      ['ankle', 'achilles', 'calf', 'calves'],
      groups: {'Calves'},
      terms: ['calf', 'jump', 'hop', 'skip', 'run', 'sprint', 'lunge'],
    ),
    _InjuryRule(
      ['foot', 'feet', 'plantar', 'toe'],
      groups: {'Feet', 'Calves'},
      terms: ['jump', 'hop', 'skip', 'run', 'sprint'],
    ),
    _InjuryRule(
      ['neck', 'cervical'],
      groups: {'Neck'},
      terms: ['shrug', 'neck', 'headstand', 'handstand'],
    ),
    _InjuryRule(['hamstring', 'hamstrings'], groups: {'Hamstrings'}),
    _InjuryRule(['groin', 'adductor', 'adductors'], groups: {'Adductors'}),
    _InjuryRule(['quad', 'quads'], groups: {'Quads'}),
    _InjuryRule(['glute', 'glutes'], groups: {'Glutes'}),
    _InjuryRule(['chest', 'pec', 'pecs'], groups: {'Chest'}),
    _InjuryRule(['bicep', 'biceps'], groups: {'Biceps'}),
    _InjuryRule(['tricep', 'triceps'], groups: {'Triceps'}),
  ];

  static final _none = RegExp(r'^\s*(no|none|n/a|nil|nothing)\b');

  bool excludes(AiCandidate candidate, List<String> injuries) {
    final name = candidate.name.toLowerCase().replaceAll('-', ' ');
    return _matching(injuries).any(
      (rule) =>
          candidate.muscleGroups.any(rule.groups.contains) ||
          rule.terms.any(
            (term) => RegExp('\\b${RegExp.escape(term)}').hasMatch(name),
          ),
    );
  }

  Iterable<_InjuryRule> _matching(List<String> injuries) {
    final words = {
      for (final note in injuries)
        if (!_none.hasMatch(note.toLowerCase()))
          ...note.toLowerCase().split(RegExp('[^a-z]+')),
    };
    // "shoulders" and "knees" mean the same areas.
    return _rules.where(
      (rule) => rule.areas.any(
        (area) => words.contains(area) || words.contains('${area}s'),
      ),
    );
  }
}

class _InjuryRule {
  const _InjuryRule(
    this.areas, {
    this.groups = const {},
    this.terms = const [],
  });

  final List<String> areas;
  final Set<String> groups;
  final List<String> terms;
}
