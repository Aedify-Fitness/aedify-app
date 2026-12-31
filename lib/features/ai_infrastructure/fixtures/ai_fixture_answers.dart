import 'dart:convert';

import 'package:aedify/ai/candidate_selection/ai_candidate.dart';

/// Canned answers for the developer screen and tests. Synthetic data only.
class AiFixtureAnswers {
  AiFixtureAnswers._();

  static const candidates = [
    AiCandidate(
      id: 101,
      name: 'Barbell Bench Press',
      modality: AiCandidate.strength,
      difficulty: 'intermediate',
      muscleGroups: ['Chest'],
      equipment: 'barbell',
      mechanic: AiCandidate.compound,
      force: 'push',
    ),
    AiCandidate(
      id: 102,
      name: 'Dumbbell Row',
      modality: AiCandidate.strength,
      difficulty: 'beginner',
      muscleGroups: ['Back'],
      equipment: 'dumbbell',
      mechanic: AiCandidate.compound,
      force: 'pull',
    ),
    AiCandidate(
      id: 103,
      name: 'Push Up',
      modality: AiCandidate.strength,
      difficulty: 'beginner',
      muscleGroups: ['Chest'],
      equipment: AiCandidate.bodyweight,
      mechanic: AiCandidate.compound,
      force: 'push',
    ),
  ];

  static Map<String, Object?> set(
    int index, {
    String type = 'working',
    double? kilograms,
    int reps = 8,
  }) => {
    'set_index': index,
    'set_type': type,
    'reps': {'reps_min': reps, 'reps_max': reps},
    'weight': kilograms == null
        ? {'type': 'bodyweight_only'}
        : {'type': 'absolute', 'value_kg': kilograms},
  };

  static Map<String, Object?> exercise(
    int order,
    int? id,
    String name,
    List<Map<String, Object?>> sets, {
    String? groupKey,
  }) => {
    'order_index': order,
    'block': 'main',
    'execution_group': {
      'mode': groupKey == null ? 'single' : 'superset',
      'group_key': ?groupKey,
    },
    'exercise_id': id,
    'exercise_name': name,
    'sets': sets,
  };

  static List<Map<String, Object?>> exercises() => [
    exercise(1, 101, 'Barbell Bench Press', [
      set(1, type: 'warmup', kilograms: 20),
      set(2, type: 'warmup', kilograms: 32.5),
      set(3, type: 'warmup', kilograms: 45),
      set(4, kilograms: 60),
      set(5, kilograms: 60),
    ]),
    exercise(2, 102, 'Dumbbell Row', [
      set(1, kilograms: 24),
      set(2, kilograms: 24),
    ]),
  ];

  static Map<String, Object?> envelope(
    String type,
    Map<String, Object?> data, {
    String status = 'success',
    String message = 'Here is your draft.',
  }) => {
    'schema_version': 1,
    'response_type': type,
    'status': status,
    'user_message': message,
    'data': data,
  };

  static Map<String, Object?> dailyWorkout() => envelope('daily_workout', {
    'workout': {
      'name': 'Upper body',
      'source': 'ai-generated',
      'goal_tags': ['build_muscle'],
      'session_intent': 'hypertrophy',
      'exercises': exercises(),
    },
  });

  static Map<String, Object?> programme({int weeks = 8, int days = 2}) =>
      envelope('multi_week_program', {
        'program': {
          'name': 'Eight weeks',
          'source': 'ai-generated',
          'generation_path': 'general',
          'output_mode': 'template_based',
          'goal_tags': ['build_muscle'],
          'duration_weeks': weeks,
          'days_per_week': days,
          'workout_templates': [
            {'template_key': 'A', 'name': 'Day A', 'exercises': exercises()},
          ],
          'weekly_schedule': [
            for (var week = 1; week <= weeks; week++)
              {
                'week_number': week,
                'is_deload': week == 4,
                'days': [
                  for (var day = 1; day <= days; day++)
                    {'day_index': day, 'template_key': 'A'},
                ],
              },
          ],
          'progression_rules': [
            {
              'rule_key': 'add_load',
              'applies_to': {
                'template_keys': ['A'],
                'exercise_ids': [101],
                'set_type': 'working',
              },
            },
          ],
          'warmup_policy': {'max_percent_of_working_weight': 80},
          'deload_rules': {'included': true},
        },
      });

  static Map<String, Object?> workoutImport() =>
      envelope('external_workout_import', {
        'import_summary': {
          'detected_content_type': 'saved_workout',
          'detected_units': 'kg',
          'confidence': 'high',
          'missing_or_unclear_items': <String>[],
        },
        'workout': {
          'name': 'Imported day',
          'source': 'custom',
          'creation_method': 'ai_file_import',
          'import_origin': 'external_file',
          'exercises': [
            exercise(1, null, 'Bench', [set(1, kilograms: 60)]),
          ],
        },
        'exercise_resolution': {
          'matched': <Object>[],
          'ambiguous': <Object>[],
          'unmatched': [
            {'source_exercise_name': 'Bench', 'requires_user_resolution': true},
          ],
        },
        'needs_user_review': false,
      });

  static Map<String, Object?> physique() =>
      envelope('progress_physique_analysis', {
        'analysis_scope': 'single check-in',
        'media_used': ['front'],
        'estimated_body_fat_percent_min': 16,
        'estimated_body_fat_percent_max': 20,
        'confidence_level': 'low',
        'confidence_notes': ['One angle only.'],
        'overall_summary': 'Balanced build, roughly 16-20% body fat.',
        'disclaimer': 'Approximate visual feedback, not medical advice.',
      });

  static String encode(Map<String, Object?> answer) => jsonEncode(answer);

  /// The bench press replaced by an exercise that was never offered.
  static String inventedExercise() {
    final answer = dailyWorkout();
    final data = answer['data']! as Map<String, Object?>;
    final workout = data['workout']! as Map<String, Object?>;
    final list = workout['exercises']! as List<Map<String, Object?>>;
    list.first['exercise_id'] = 999999;
    return encode(answer);
  }
}
