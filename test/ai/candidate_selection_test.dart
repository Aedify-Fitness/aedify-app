import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/candidate_selection/ai_candidate_request.dart';
import 'package:aedify/ai/candidate_selection/candidate_exercise_selector.dart';
import 'package:aedify/ai/candidate_selection/injury_exclusion_policy.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:flutter_test/flutter_test.dart';

class _Source implements AiCandidateSource {
  _Source(this.items);

  final List<AiCandidate> items;
  AiCandidateFilter? filter;

  @override
  Future<List<AiCandidate>> query(AiCandidateFilter filter) async {
    this.filter = filter;
    return [
      for (final item in items)
        if (!filter.excludedIds.contains(item.id)) item,
    ];
  }

  @override
  Future<List<AiCandidate>> byIds(Set<int> ids) async => [
    for (final item in items)
      if (ids.contains(item.id)) item,
  ];
}

void main() {
  const groups = ['Chest', 'Back', 'Quads', 'Shoulders', 'Triceps', 'Core'];
  final library = [
    for (var id = 1; id <= 300; id++)
      AiCandidate(
        id: id,
        name: 'Exercise $id',
        modality: id % 15 == 0 ? 'cardio' : 'strength',
        muscleGroups: [groups[id % groups.length]],
        equipment: 'barbell',
        mechanic: id.isEven ? 'compound' : 'isolation',
      ),
  ];
  AiCandidateRequest request({
    Set<int> excluded = const {},
    Set<int> required = const {},
    Set<int>? only,
    Set<String> focus = const {},
    List<String> injuries = const [],
  }) => AiCandidateRequest(
    experience: ExperienceLevel.intermediate,
    equipment: const {},
    goals: const {GoalTag.buildMuscle},
    excludedIds: excluded,
    requiredIds: required,
    onlyIds: only,
    focusGroups: focus,
    injuries: injuries,
  );
  const limits = AiCandidateLimits(60, 80);

  test('caps the list, keeps hard filters and is deterministic', () async {
    final source = _Source(library);
    final selector = CandidateExerciseSelector(source: source);
    final first = await selector.select(
      request(excluded: {2}, required: {299}, focus: {'Chest'}),
      limits: limits,
    );
    final again =
        await CandidateExerciseSelector(
          source: _Source(library.reversed.toList()),
        ).select(
          request(excluded: {2}, required: {299}, focus: {'Chest'}),
          limits: limits,
        );
    expect(first.candidates, hasLength(80));
    expect(first.ids, hasLength(80));
    expect(first.ids, isNot(contains(2)));
    expect(first.ids, contains(299));
    expect(
      again.candidates.map((item) => item.id),
      first.candidates.map((item) => item.id),
    );
    // No equipment means bodyweight, never "anything".
    expect(source.filter!.equipment, {EquipmentTag.bodyweight});
    expect(
      first.candidates.where((item) => item.muscleGroups.first == 'Chest'),
      isNotEmpty,
    );
  });

  test('flags a list below the minimum and allows exact IDs', () async {
    final selector = CandidateExerciseSelector(
      source: _Source(library.take(5).toList()),
    );
    final few = await selector.select(request(), limits: limits);
    expect(few.isBelowMinimum, isTrue);
    final exact = await selector.select(request(only: {3, 1}));
    expect(exact.candidates.map((item) => item.id), [1, 3]);
    expect(
      (await selector.select(request(only: {1, 999}))).isBelowMinimum,
      isTrue,
    );
  });

  test('injury notes exclude matching exercises', () {
    const policy = InjuryExclusionPolicy();
    const squat = AiCandidate(
      id: 1,
      name: 'Barbell Squat',
      modality: 'strength',
      muscleGroups: ['Quads'],
    );
    const curl = AiCandidate(
      id: 2,
      name: 'Dumbbell Curl',
      modality: 'strength',
      muscleGroups: ['Biceps'],
    );
    expect(policy.excludes(squat, ['Sore left knees']), isTrue);
    expect(policy.excludes(curl, ['Sore left knees']), isFalse);
    expect(policy.excludes(squat, ['None']), isFalse);
  });

  test('prompt fields are an allowlist', () {
    expect(library.first.toPromptJson().keys, [
      'id',
      'name',
      'muscle_groups',
      'modality',
      'equipment',
      'mechanic',
    ]);
  });
}
