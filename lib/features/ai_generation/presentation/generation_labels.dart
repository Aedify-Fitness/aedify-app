import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_equipment_step.dart';
import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_role.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:aedify/shared/domain/weight_prescription_type.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';

/// Display text for generator choices and drafts.
abstract final class GenerationLabels {
  static String split(WorkoutSplit split) => switch (split) {
    WorkoutSplit.fullBody => AiGenerationStrings.fullBody,
    WorkoutSplit.upper => AiGenerationStrings.upper,
    WorkoutSplit.lower => AiGenerationStrings.lower,
    WorkoutSplit.push => AiGenerationStrings.push,
    WorkoutSplit.pull => AiGenerationStrings.pull,
    WorkoutSplit.legs => AiGenerationStrings.legs,
  };

  static String periodisation(PeriodisationModel? model) => switch (model) {
    PeriodisationModel.linear => AiGenerationStrings.linear,
    PeriodisationModel.block => AiGenerationStrings.block,
    PeriodisationModel.undulating => AiGenerationStrings.undulating,
    null => AiGenerationStrings.periodisationAuto,
  };

  /// The stored model name; unknown ones are shown as written.
  static String periodisationName(String code) {
    final model = PeriodisationModel.fromDb(code);
    return model == null ? code.replaceAll('_', ' ') : periodisation(model);
  }

  /// Remarks from the local checks that the user can act on.
  static String? warnings(List<String> codes) {
    final lines = [
      for (final code in codes)
        if (code == AiIssueCode.restBelowMinimum.code)
          AiGenerationStrings.restRaised
        else if (code == AiIssueCode.exerciseNameCorrected.code)
          AiGenerationStrings.nameCorrected
        else if (code == AiIssueCode.programmeDeloadSpacing.code)
          AiGenerationStrings.deloadSpacing
        else if (code == AiIssueCode.tooManyWarmups.code)
          AiGenerationStrings.manyWarmups
        else if (code == AiIssueCode.primaryLiftInSuperset.code)
          AiGenerationStrings.primaryInSuperset
        else if (code == AiIssueCode.maxTestUnrequested.code)
          AiGenerationStrings.maxTest
        else if (code == AiIssueCode.programmeMissingCardio.code)
          AiGenerationStrings.missingCardio
        else if (code == AiIssueCode.programmeLowFrequency.code)
          AiGenerationStrings.lowFrequency
        else if (code == AiIssueCode.beginnerRoutineChanged.code)
          AiGenerationStrings.routineChanged,
    ];
    return lines.isEmpty ? null : lines.join('\n');
  }

  static String equipment(EquipmentTag tag) {
    for (final (item, label, _) in OnboardingEquipment.grid) {
      if (item == tag) return label;
    }
    return switch (tag) {
      EquipmentTag.bodyweight => AiGenerationStrings.bodyweight,
      EquipmentTag.plate => AiGenerationStrings.plates,
      EquipmentTag.vitruvian => AiGenerationStrings.vitruvian,
      _ => AiGenerationStrings.otherEquipment,
    };
  }

  static String style(GeneratedTrainingStyle style) => switch (style) {
    GeneratedTrainingStyle.strengthHypertrophy =>
      AiGenerationStrings.strengthHypertrophy,
    GeneratedTrainingStyle.powerbuilding => AiGenerationStrings.powerbuilding,
  };

  static String role(ExerciseRole role) => switch (role) {
    ExerciseRole.primary => AiGenerationStrings.primaryLift,
    ExerciseRole.secondary => AiGenerationStrings.secondaryLift,
    ExerciseRole.tertiary => AiGenerationStrings.accessory,
    ExerciseRole.conditioning => AiGenerationStrings.conditioning,
    ExerciseRole.mobilityRecovery => AiGenerationStrings.mobility,
  };

  static String? week(WeekType type) => switch (type) {
    WeekType.deload => AiGenerationStrings.deload,
    WeekType.taper => AiGenerationStrings.taper,
    WeekType.test => AiGenerationStrings.testWeek,
    WeekType.strength => AiGenerationStrings.strengthWeek,
    WeekType.hypertrophy => AiGenerationStrings.hypertrophyWeek,
    WeekType.normal => null,
  };

  /// `8`, `8-10`, or null for timed and distance sets.
  static String? repRange(SetPrescriptionDraft set) {
    if (set.prescribedRepsExact case final exact?) return '$exact';
    final low = set.prescribedRepsMin;
    final high = set.prescribedRepsMax;
    if (low == null) return high == null ? null : '$high';
    return high == null ? '$low' : '$low–$high';
  }

  static String amount(SetPrescriptionDraft set) => [
    if (repRange(set) case final reps?) AiGenerationStrings.reps(reps),
    if (set.durationSeconds case final seconds?)
      AiGenerationStrings.seconds(seconds),
    if (set.distanceMeters case final metres?)
      AiGenerationStrings.metres(WeightFormatter.number(metres)),
  ].join(' ');

  /// `60 kg`, `75% 1RM`, `bodyweight`, or null when nothing is planned.
  static String? load(SetPrescriptionDraft set, PreferredUnit unit) {
    final kilograms = set.prescribedWeightKg;
    if (kilograms != null && kilograms > 0) {
      return WeightFormatter.label(kilograms, unit);
    }
    if (set.prescribedWeightPct1rm case final fraction?) {
      return AiGenerationStrings.percentOfMax(
        WeightFormatter.number(fraction * 100),
      );
    }
    return set.weightPrescriptionType == WeightPrescriptionType.bodyweightOnly
        ? AiGenerationStrings.bodyweightLoad
        : null;
  }

  static String? effort(SetPrescriptionDraft set) {
    final low = set.prescribedRpeMin;
    final high = set.prescribedRpeMax;
    if (low != null || high != null) {
      final from = WeightFormatter.number(low ?? high!);
      final to = WeightFormatter.number(high ?? low!);
      return AiGenerationStrings.rpe(from == to ? from : '$from–$to');
    }
    return set.prescribedRir == null
        ? null
        : AiGenerationStrings.rir(set.prescribedRir!);
  }

  /// One line per run of identical sets: `3 × 8 reps · 60 kg · RPE 8`.
  static List<String> setLines(
    Iterable<SetPrescriptionDraft> sets,
    PreferredUnit unit,
  ) {
    final lines = <String>[];
    String? current;
    var count = 0;
    void close() {
      final text = current;
      if (text != null) lines.add('$count × $text');
    }

    for (final set in sets) {
      final text = [amount(set), ?load(set, unit), ?effort(set)].join(' · ');
      if (text != current) {
        close();
        current = text;
        count = 0;
      }
      count++;
    }
    close();
    return lines;
  }
}
