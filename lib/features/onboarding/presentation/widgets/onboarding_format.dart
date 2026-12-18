import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Display formatting for onboarding values. Canonical values stay metric;
/// conversion happens here, at the UI layer (PRD FR-1.2.6).
class OnboardingFormat {
  OnboardingFormat._();

  static final _number = NumberFormat('0.#');
  static final _date = DateFormat('dd / MM / yyyy');

  /// Digits with at most one decimal point.
  static final decimalInput = <TextInputFormatter>[
    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,4}(\.\d{0,2})?')),
  ];

  /// Whole numbers only.
  static final integerInput = <TextInputFormatter>[
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(3),
  ];

  static String number(double value) => _number.format(value);

  static String date(DateTime value) => _date.format(value);

  /// Display text for a canonical weight, or '' when unset.
  static String weightInput(double? kg, PreferredUnit unit) =>
      kg == null ? '' : number(unit.toDisplayWeight(kg));

  /// Display text for a canonical height, or '' when unset.
  static String heightInput(double? cm, PreferredUnit unit) =>
      cm == null ? '' : number(unit.toDisplayHeight(cm));

  static String weight(double kg, PreferredUnit unit) =>
      '${number(unit.toDisplayWeight(kg))} ${unit.weightUnit}';

  static String height(double cm, PreferredUnit unit) =>
      '${number(unit.toDisplayHeight(cm))} ${unit.heightUnit}';

  static String goal(GoalTag goal) => switch (goal) {
    GoalTag.buildMuscle => AppStrings.onboardingGoalBuildMuscle,
    GoalTag.increaseStrength => AppStrings.onboardingGoalIncreaseStrength,
    GoalTag.loseWeight => AppStrings.onboardingGoalLoseWeight,
    GoalTag.improveEndurance => AppStrings.onboardingGoalImproveEndurance,
    GoalTag.generalFitness => AppStrings.onboardingGoalGeneralFitness,
    GoalTag.flexibility => AppStrings.onboardingGoalFlexibility,
  };

  static String experience(ExperienceLevel level) => switch (level) {
    ExperienceLevel.novice ||
    ExperienceLevel.beginner => OnboardingStrings.beginnerShort,
    ExperienceLevel.intermediate => OnboardingStrings.intermediateShort,
    ExperienceLevel.advanced => OnboardingStrings.advancedShort,
  };

  static String units(PreferredUnit unit) => switch (unit) {
    PreferredUnit.metric => AppStrings.metricUnits,
    PreferredUnit.imperial => AppStrings.imperialUnits,
  };
}
