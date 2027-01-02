import 'dart:convert';

import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/ai/schemas/ai_schema_registry.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/ai_validation_result.dart';
import 'package:aedify/ai/validation/beginner_policy_validator.dart';
import 'package:aedify/ai/validation/content_leak_validator.dart';
import 'package:aedify/ai/validation/import_validator.dart';
import 'package:aedify/ai/validation/json_read.dart';
import 'package:aedify/ai/validation/physique_validator.dart';
import 'package:aedify/ai/validation/plan_content_validator.dart';
import 'package:aedify/ai/validation/programme_change_validator.dart';
import 'package:aedify/ai/validation/programme_validator.dart';
import 'package:aedify/ai/validation/schema_version_validator.dart';
import 'package:aedify/ai/validation/workout_validator.dart';
import 'package:aedify/core/validation/json_schema_validator.dart';

/// Decides, on the device, whether an AI answer may reach the user.
///
/// Order: JSON, envelope, leaks, schema, then training and safety rules.
class AiResponseValidator {
  const AiResponseValidator({
    JsonSchemaValidator schema = const JsonSchemaValidator(),
    SchemaVersionValidator version = const SchemaVersionValidator(),
    ContentLeakValidator leaks = const ContentLeakValidator(),
    BeginnerPolicyValidator beginners = const BeginnerPolicyValidator(),
    WorkoutValidator workouts = const WorkoutValidator(),
    ProgrammeValidator programmes = const ProgrammeValidator(),
    ProgrammeChangeValidator changes = const ProgrammeChangeValidator(),
    ImportValidator imports = const ImportValidator(),
    PhysiqueValidator physique = const PhysiqueValidator(),
    PlanContentValidator content = const PlanContentValidator(),
  }) : _schema = schema,
       _version = version,
       _leaks = leaks,
       _beginners = beginners,
       _workouts = workouts,
       _programmes = programmes,
       _changes = changes,
       _imports = imports,
       _physique = physique,
       _content = content;

  final JsonSchemaValidator _schema;
  final SchemaVersionValidator _version;
  final ContentLeakValidator _leaks;
  final BeginnerPolicyValidator _beginners;
  final WorkoutValidator _workouts;
  final ProgrammeValidator _programmes;
  final ProgrammeChangeValidator _changes;
  final ImportValidator _imports;
  final PhysiqueValidator _physique;
  final PlanContentValidator _content;

  static const _envelopeKeys = {
    'schema_version',
    'response_type',
    'status',
    'user_message',
    'data',
  };

  /// A whole answer wrapped in one code fence, with nothing around it.
  static final _fenced = RegExp(r'^```(?:json)?\s*\n([\s\S]*?)\n?```$');

  AiValidationResult validate(
    String raw,
    AiValidationContext context, {
    bool isTruncated = false,
  }) {
    final issues = <AiValidationIssue>[
      if (isTruncated) const AiValidationIssue(AiIssueCode.outputTruncated),
    ];
    var text = raw.trim();
    final fenced = _fenced.firstMatch(text);
    if (fenced != null) {
      text = fenced[1]!.trim();
      issues.add(const AiValidationIssue(AiIssueCode.markdownWrapped));
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      return AiValidationResult(
        issues: [
          ...issues,
          const AiValidationIssue(
            AiIssueCode.invalidJson,
            expected: 'one JSON object and nothing else',
          ),
        ],
      );
    }
    if (decoded is! Map<String, Object?>) {
      return AiValidationResult(
        issues: [
          ...issues,
          const AiValidationIssue(
            AiIssueCode.invalidJson,
            expected: 'a JSON object',
          ),
        ],
      );
    }

    final version = _version.validate(decoded['schema_version']);
    if (version != null) {
      return AiValidationResult(issues: [...issues, version]);
    }
    final status = AiResponseStatus.fromCode(decoded['status']);
    if (status == null) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.invalidStatus,
          path: r'$.status',
          expected: 'success, partial_success, needs_input or blocked',
        ),
      );
      return AiValidationResult(issues: issues);
    }
    if (!decoded.keys.every(_envelopeKeys.contains)) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.unexpectedTopLevelField,
          expected: 'only the five envelope fields',
        ),
      );
    }
    issues.addAll(_leaks.validate(decoded, sourceText: context.sourceText));

    final type = _responseType(decoded, status, context);
    if (type == null) {
      issues.add(
        AiValidationIssue(
          AiIssueCode.unexpectedResponseType,
          path: r'$.response_type',
          expected: context.expectedTypes.map((type) => type.code).join(' or '),
        ),
      );
      return AiValidationResult(issues: issues);
    }

    // `needs_input` and `blocked` may keep the original response type.
    final checked = _schema.validate({
      for (final key in _envelopeKeys)
        if (decoded.containsKey(key)) key: decoded[key],
      'response_type': type.code,
      if (type == AiResponseType.needsInput || type == AiResponseType.blocked)
        'data': decoded['data'] ?? const <String, Object?>{},
    }, AiSchemaRegistry.schemaFor(type));
    for (final issue in checked.issues) {
      issues.add(
        AiValidationIssue(
          issue.path.endsWith('.set_type')
              ? AiIssueCode.missingSetType
              : AiIssueCode.schemaMismatch,
          path: issue.path,
          expected: issue.keyword == 'required'
              ? 'required'
              : '${issue.keyword}: ${issue.expected}',
        ),
      );
    }
    if (checked.removedPaths.isNotEmpty) {
      issues.add(
        AiValidationIssue(
          AiIssueCode.unlistedFieldRemoved,
          path: checked.removedPaths.first,
        ),
      );
    }
    // Rule checks read typed fields, so they need a schema-clean answer.
    if (!checked.isValid) return AiValidationResult(issues: issues);

    final clean = checked.value! as Map<String, Object?>;
    final data = JsonRead.map(clean['data']);
    final message = clean['user_message']! as String;
    issues.addAll(_rules(type, data, message, context));

    final result = AiValidationResult(issues: issues);
    if (!result.isUsable) return result;
    return AiValidationResult(
      issues: issues,
      envelope: AiEnvelope(
        schemaVersion: decoded['schema_version']! as int,
        responseType: type,
        status: status,
        userMessage: message,
        data: data,
      ),
    );
  }

  AiResponseType? _responseType(
    Map<String, Object?> decoded,
    AiResponseStatus status,
    AiValidationContext context,
  ) {
    final type = AiResponseType.fromCode(decoded['response_type']);
    final outcome = switch (status) {
      AiResponseStatus.needsInput => AiResponseType.needsInput,
      AiResponseStatus.blocked => AiResponseType.blocked,
      _ => null,
    };
    if (outcome != null) {
      return type == outcome || context.expectedTypes.contains(type)
          ? outcome
          : null;
    }
    return context.expectedTypes.contains(type) ? type : null;
  }

  List<AiValidationIssue> _rules(
    AiResponseType type,
    Map<String, Object?> data,
    String message,
    AiValidationContext context,
  ) {
    final beginner = _beginners.validate(data, context);
    return switch (type) {
      AiResponseType.dailyWorkout || AiResponseType.chatSavedWorkout => [
        ...beginner,
        ..._workouts.validate(
          JsonRead.maps(JsonRead.map(data['workout'])['exercises']),
          r'$.data.workout.exercises',
          context,
        ),
        ..._content.workout(JsonRead.map(data['workout']), context),
      ],
      AiResponseType.multiWeekProgram || AiResponseType.chatSavedProgramme => [
        ...beginner,
        ..._programmes.validate(JsonRead.map(data['program']), context),
        ..._content.programme(JsonRead.map(data['program']), context),
      ],
      AiResponseType.programUpdate => [
        ...beginner,
        ..._changes.update(JsonRead.map(data['program_update']), context),
      ],
      AiResponseType.deloadWeek => [
        ...beginner,
        ..._changes.deload(JsonRead.map(data['deload_week']), context),
      ],
      AiResponseType.plateauPlan => [
        ...beginner,
        ..._changes.plateau(JsonRead.map(data['plateau_plan']), context),
      ],
      AiResponseType.externalProgramImport ||
      AiResponseType.externalWorkoutImport => _imports.draft(data, context),
      AiResponseType.externalExerciseMatch => _imports.matches(data, context),
      AiResponseType.physiqueAnalysis => _physique.validate(data, message),
      AiResponseType.needsInput || AiResponseType.blocked => const [],
    };
  }
}
