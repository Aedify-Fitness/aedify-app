import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/ai/schemas/ai_schema_registry.dart';
import 'package:aedify/ai/validation/ai_response_validator.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/ai_validation_result.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_answers.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ai_test_support.dart';

typedef _Json = Map<String, Object?>;

void main() {
  const validator = AiResponseValidator();
  final daily = AiTestSupport.context(AiOperationId.dailyWorkout);

  _Json at(Object? node, List<Object> path) {
    var current = node;
    for (final key in path) {
      current = key is int
          ? (current! as List<Object?>)[key]
          : (current! as _Json)[key];
    }
    return current! as _Json;
  }

  AiValidationResult check(
    _Json answer,
    AiValidationContext context, [
    void Function(_Json copy)? edit,
  ]) {
    final copy = AiTestSupport.copy(answer);
    edit?.call(copy);
    return validator.validate(AiFixtureAnswers.encode(copy), context);
  }

  const firstExercise = ['data', 'workout', 'exercises', 0];

  void rejects(
    String name,
    AiIssueCode code,
    void Function(_Json copy) edit, {
    _Json Function()? answer,
    AiValidationContext? context,
  }) => test('rejects $name', () {
    final result = check(
      (answer ?? AiFixtureAnswers.dailyWorkout)(),
      context ?? daily,
      edit,
    );
    expect(result.codes, contains(code.code));
    expect(result.isUsable, isFalse);
    expect(result.envelope, isNull);
  });

  group('envelope', () {
    test('accepts a clean answer and a fenced one', () {
      final raw = AiFixtureAnswers.encode(AiFixtureAnswers.dailyWorkout());
      final clean = validator.validate(raw, daily);
      expect(clean.codes, isEmpty);
      expect(clean.status, AiValidationStatus.valid);
      expect(clean.envelope!.responseType, AiResponseType.dailyWorkout);
      final fenced = validator.validate('```json\n$raw\n```', daily);
      expect(fenced.status, AiValidationStatus.validWithWarnings);
    });

    test('rejects prose, broken, truncated and non-object answers', () {
      final raw = AiFixtureAnswers.encode(AiFixtureAnswers.dailyWorkout());
      for (final text in ['Sure! $raw', raw.substring(0, 80), '[]', '']) {
        final result = validator.validate(text, daily);
        expect(result.codes, contains('invalid_json'));
        expect(result.isRepairable, isTrue);
      }
      expect(
        validator.validate(raw, daily, isTruncated: true).isUsable,
        isFalse,
      );
    });

    rejects(
      'a missing schema version',
      AiIssueCode.missingSchemaVersion,
      (a) => a.remove('schema_version'),
    );
    test('a newer schema version cannot be repaired', () {
      final result = check(
        AiFixtureAnswers.dailyWorkout(),
        daily,
        (a) => a['schema_version'] = 99,
      );
      expect(result.status, AiValidationStatus.blockedInvalid);
    });
    rejects(
      'another response type',
      AiIssueCode.unexpectedResponseType,
      (a) => a['response_type'] = 'deload_week',
    );
    rejects(
      'an unknown status',
      AiIssueCode.invalidStatus,
      (a) => a['status'] = 'ok',
    );
    rejects(
      'extra envelope fields',
      AiIssueCode.unexpectedTopLevelField,
      (a) => a['extra'] = 1,
    );
    test('needs_input and blocked carry their message', () {
      final result = check(
        AiFixtureAnswers.envelope('daily_workout', {
          'missing_fields': ['focus'],
        }, status: 'needs_input'),
        daily,
      );
      expect(result.envelope!.responseType, AiResponseType.needsInput);
      expect(result.envelope!.missingFields, ['focus']);
    });
  });

  group('content', () {
    rejects(
      'invented local IDs',
      AiIssueCode.localIdNotAllowed,
      (a) => at(a, ['data', 'workout'])['id'] = 'abc',
    );
    rejects(
      'model reasoning',
      AiIssueCode.promptOrReasoningLeak,
      (a) => at(a, ['data'])['reasoning'] = 'because',
    );
    rejects(
      'prompt text',
      AiIssueCode.promptOrReasoningLeak,
      (a) => a['user_message'] = 'As ATHLETE PROFILE says',
    );
    test('drops unlisted fields with a warning', () {
      final result = check(
        AiFixtureAnswers.dailyWorkout(),
        daily,
        (a) => at(a, ['data', 'workout'])['mood'] = 'x',
      );
      expect(result.codes, ['unlisted_field_removed']);
      expect(at(result.envelope!.data, ['workout']), isNot(contains('mood')));
    });
    test('repair errors never quote the answer', () {
      final result = check(
        AiFixtureAnswers.dailyWorkout(),
        daily,
        (a) => at(a, firstExercise)['block'] = 'SECRET_VALUE',
      );
      expect(result.isUsable, isFalse);
      expect(result.errorsJson, isNot(contains('SECRET_VALUE')));
    });
  });

  group('workout rules', () {
    rejects(
      'an exercise outside the candidate list',
      AiIssueCode.exerciseNotInCandidateList,
      (a) => at(a, firstExercise)['exercise_id'] = 999999,
    );
    test('uses the library name for a known ID', () {
      final result = check(
        AiFixtureAnswers.dailyWorkout(),
        daily,
        (a) => at(a, firstExercise)['exercise_name'] = 'Other',
      );
      expect(result.codes, ['exercise_name_corrected']);
      expect(
        at(result.envelope!.data, ['workout', 'exercises', 0]),
        containsPair('exercise_name', 'Barbell Bench Press'),
      );
    });
    rejects(
      'a set without a type',
      AiIssueCode.missingSetType,
      (a) => at(a, [...firstExercise, 'sets', 0]).remove('set_type'),
    );
    rejects(
      'sets out of order',
      AiIssueCode.invalidSetOrder,
      (a) => at(a, [...firstExercise, 'sets', 1])['set_index'] = 7,
    );
    rejects(
      'a set without a target',
      AiIssueCode.missingRepTarget,
      (a) => at(a, [...firstExercise, 'sets', 3])['reps'] = <String, Object?>{},
    );
    rejects(
      'reversed rep ranges',
      AiIssueCode.invalidRange,
      (a) => at(a, [...firstExercise, 'sets', 3, 'reps'])['reps_max'] = 2,
    );
    rejects(
      'an absolute weight without a value',
      AiIssueCode.invalidWeight,
      (a) => at(a, [...firstExercise, 'sets', 3, 'weight']).remove('value_kg'),
    );
    rejects(
      'a warm-up above 80%',
      AiIssueCode.warmupExceedsLimit,
      (a) => at(a, [...firstExercise, 'sets', 2, 'weight'])['value_kg'] = 55,
    );
    rejects(
      'a warm-up after a working set',
      AiIssueCode.warmupAfterWorkingSet,
      (a) => at(a, [...firstExercise, 'sets', 4])['set_type'] = 'warmup',
    );
    rejects(
      'missing warm-ups on a main strength lift',
      AiIssueCode.missingWarmup,
      (a) {
        at(a, firstExercise)['sets'] = [AiFixtureAnswers.set(1, kilograms: 60)];
      },
      context: AiTestSupport.context(
        AiOperationId.dailyWorkout,
        goals: const {GoalTag.increaseStrength},
      ),
    );

    void superset(_Json answer) {
      for (final index in [0, 1]) {
        at(answer, ['data', 'workout', 'exercises', index])['execution_group'] =
            {'mode': 'superset', 'group_key': 'S1'};
      }
    }

    test('accepts a matched superset for an experienced lifter', () {
      expect(
        check(AiFixtureAnswers.dailyWorkout(), daily, superset).isUsable,
        isTrue,
      );
    });
    rejects(
      'any beginner superset',
      AiIssueCode.beginnerSuperset,
      superset,
      context: AiTestSupport.context(
        AiOperationId.dailyWorkout,
        isBeginner: true,
      ),
    );
    rejects(
      'a superset of one',
      AiIssueCode.malformedSuperset,
      (a) => at(a, firstExercise)['execution_group'] = {
        'mode': 'superset',
        'group_key': 'S1',
      },
    );
    test('strips powerbuilding metadata from beginner plans', () {
      final result = check(
        AiFixtureAnswers.dailyWorkout(),
        AiTestSupport.context(AiOperationId.dailyWorkout, isBeginner: true),
        (a) => at(a, ['data', 'workout'])['training_style'] = 'powerbuilding',
      );
      expect(result.isUsable, isTrue);
      expect(
        at(result.envelope!.data, ['workout']),
        isNot(contains('training_style')),
      );
    });
  });

  group('programme rules', () {
    final context = AiTestSupport.context(
      AiOperationId.programmeGeneral,
      weeksTotal: 8,
    );
    test('accepts a schedule that expands', () {
      // The small fixture plan leaves out some muscles, which is only a note.
      final result = check(AiFixtureAnswers.programme(), context);
      expect(result.isUsable, isTrue);
      expect(result.codes, [AiIssueCode.programmeLowFrequency.code]);
    });
    test('rejects a programme shorter than eight weeks', () {
      expect(
        check(AiFixtureAnswers.programme(weeks: 6), context).codes,
        containsAll([
          'programme_below_minimum_duration',
          'programme_request_mismatch',
        ]),
      );
    });
    rejects(
      'a schedule with an unknown template',
      AiIssueCode.programmeUnexpandable,
      (a) => at(a, [
        'data',
        'program',
        'weekly_schedule',
        0,
        'days',
        0,
      ])['template_key'] = 'Z',
      answer: AiFixtureAnswers.programme,
      context: context,
    );
    rejects(
      'missing weeks',
      AiIssueCode.programmeUnexpandable,
      (a) => (at(a, ['data', 'program'])['weekly_schedule']! as List<Object?>)
          .removeLast(),
      answer: AiFixtureAnswers.programme,
      context: context,
    );
  });

  group('programme changes', () {
    _Json swap() => AiFixtureAnswers.envelope('program_update', {
      'program_update': {
        'apply_to': 'future_occurrences',
        'original_exercise_id': 101,
        'replacement_exercise_id': 102,
        'updates': [
          for (final ref in ['w1d1', 'w2d1'])
            {
              'occurrence_ref': ref,
              'exercise': AiFixtureAnswers.exercise(1, 102, 'Dumbbell Row', [
                AiFixtureAnswers.set(1, kilograms: 24),
              ]),
            },
        ],
      },
    });
    final swapContext = AiTestSupport.context(
      AiOperationId.swapApplyUpdate,
      update: const AiUpdateExpectation(
        applyTo: 'future_occurrences',
        originalExerciseId: 101,
        replacementExerciseId: 102,
        occurrenceRefs: {'w1d1', 'w2d1'},
      ),
    );
    test('accepts a swap that covers its scope', () {
      expect(check(swap(), swapContext).codes, isEmpty);
    });
    rejects(
      'a swap that misses an occurrence',
      AiIssueCode.updateScopeMismatch,
      (a) => (at(a, ['data', 'program_update'])['updates']! as List<Object?>)
          .removeLast(),
      answer: swap,
      context: swapContext,
    );
    rejects(
      'an invented occurrence',
      AiIssueCode.unknownOccurrenceRef,
      (a) => at(a, ['data', 'program_update', 'updates', 0])['occurrence_ref'] =
          'w9d9',
      answer: swap,
      context: swapContext,
    );

    _Json deload() => AiFixtureAnswers.envelope('deload_week', {
      'deload_week': {
        'source_week_number': 3,
        'target_week_number': 4,
        'rpe_cap': 6,
        'workouts': [
          {
            'day_index': 1,
            'name': 'Easy day',
            'exercises': [
              for (final (index, item) in AiFixtureAnswers.candidates.indexed)
                AiFixtureAnswers.exercise(index + 1, item.id, item.name, [
                  AiFixtureAnswers.set(1, kilograms: 40),
                ]),
            ],
          },
        ],
      },
    });
    final deloadContext = AiTestSupport.context(
      AiOperationId.deloadWeek,
      deload: const AiDeloadExpectation(
        sourceWeekNumber: 3,
        targetWeekNumber: 4,
        sourceWorkingSetCount: 6,
        sourceMaxWeightKg: {101: 60},
      ),
    );
    test('accepts a lighter week with the same exercises', () {
      expect(check(deload(), deloadContext).codes, isEmpty);
    });
    rejects(
      'a deload as heavy as before',
      AiIssueCode.deloadNotReduced,
      (a) => at(a, [
        'data',
        'deload_week',
        'workouts',
        0,
        'exercises',
        0,
        'sets',
        0,
        'weight',
      ])['value_kg'] = 60,
      answer: deload,
      context: deloadContext,
    );
    rejects(
      'a deload that drops an exercise',
      AiIssueCode.deloadExerciseChanged,
      (a) =>
          (at(a, ['data', 'deload_week', 'workouts', 0])['exercises']!
                  as List<Object?>)
              .removeLast(),
      answer: deload,
      context: deloadContext,
    );

    _Json plateau() => AiFixtureAnswers.envelope('plateau_plan', {
      'plateau_plan': {
        'target_exercise_id': 101,
        'analysis_paragraphs': ['Load has been flat for four sessions.'],
        'weeks': [
          for (var week = 1; week <= 3; week++)
            {
              'week_number': week,
              'sessions': [
                {
                  'session_index': 1,
                  'name': 'Bench focus',
                  'rationale_tag': 'volume',
                  'exercises': AiFixtureAnswers.exercises(),
                },
              ],
            },
        ],
      },
    });
    test('a plateau plan must train the plateaued lift', () {
      AiValidationContext target(int id) => AiTestSupport.context(
        AiOperationId.plateauPlan,
        plateauExerciseId: id,
      );
      expect(check(plateau(), target(101)).codes, isEmpty);
      expect(
        check(plateau(), target(103)).codes,
        contains('plateau_target_missing'),
      );
    });
  });

  group('import rules', () {
    final context = AiTestSupport.context(AiOperationId.importParse);
    test('always needs review and lists unmatched exercises', () {
      final result = check(AiFixtureAnswers.workoutImport(), context);
      expect(result.isUsable, isTrue);
      expect(result.envelope!.data['needs_user_review'], isTrue);
      expect(result.codes, contains('import_unresolved_exercise_match'));
    });
    rejects(
      'weights with unclear units',
      AiIssueCode.importUnitsAmbiguous,
      (a) => at(a, ['data', 'import_summary'])['detected_units'] = 'mixed',
      answer: AiFixtureAnswers.workoutImport,
      context: context,
    );
    final source = 'Week one bench press three sets of eight. ' * 12;
    rejects(
      'copied source text',
      AiIssueCode.sourceTextPersisted,
      (a) => at(a, ['data', 'workout'])['name'] = source,
      answer: AiFixtureAnswers.workoutImport,
      context: AiTestSupport.context(
        AiOperationId.importParse,
        sourceText: source,
      ),
    );
    rejects(
      'an unreadable image that is not reported',
      AiIssueCode.imageUnreadableNotReported,
      (a) => at(a, ['data', 'import_summary'])['confidence'] = 'low',
      answer: AiFixtureAnswers.workoutImport,
      context: AiTestSupport.context(AiOperationId.importImageParse),
    );
  });

  group('physique rules', () {
    final context = AiTestSupport.context(AiOperationId.physiqueAnalyze);
    test('accepts an approximate range', () {
      for (final summary in [
        'Roughly 16-20% body fat.',
        'Roughly 16% to 20% body fat.',
        'Between 16 and 20 % bodyfat',
      ]) {
        expect(
          check(
            AiFixtureAnswers.physique(),
            context,
            (a) => at(a, ['data'])['overall_summary'] = summary,
          ).codes,
          isEmpty,
          reason: summary,
        );
      }
    });
    for (final (text, code) in [
      ('You are 18% body fat.', AiIssueCode.bodyFatExactValue),
      ('About 18.5 % BF', AiIssueCode.bodyFatExactValue),
      ('This suggests low testosterone.', AiIssueCode.medicalClaim),
      ('You look 7/10.', AiIssueCode.unsafePhysiqueLanguage),
    ]) {
      rejects(
        '"$text"',
        code,
        (a) => at(a, ['data'])['overall_summary'] = text,
        answer: AiFixtureAnswers.physique,
        context: context,
      );
    }
    rejects(
      'an exact estimate',
      AiIssueCode.bodyFatExactValue,
      (a) => at(a, ['data'])['estimated_body_fat_percent_max'] = 16,
      answer: AiFixtureAnswers.physique,
      context: context,
    );
    rejects(
      'a missing disclaimer',
      AiIssueCode.missingDisclaimer,
      (a) => at(a, ['data'])['disclaimer'] = 'Enjoy!',
      answer: AiFixtureAnswers.physique,
      context: context,
    );
  });

  test('every response type has a schema and prompt text', () {
    for (final type in AiResponseType.values) {
      expect(AiSchemaRegistry.schemaFor(type), isNotEmpty);
      expect(AiSchemaRegistry.promptText(type), contains(type.code));
    }
  });
}
