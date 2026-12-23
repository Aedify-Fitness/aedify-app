import 'package:aedify/features/exercise_library/custom_exercise_strings.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';

/// Copy for the library Filters sheet, the no-results state and the
/// add-exercise picker.
abstract final class ExerciseFilterStrings {
  static const title = 'Filter exercises';
  static const equipmentTitle = AppStrings.filterEquipment;
  static const mechanic = 'Mechanic';
  static const level = 'Level';
  static const show = 'Show';
  static const favouritesOnly = 'Favourites only';
  static const hideAvoided = 'Hide avoided';
  static const customOnly = 'Custom only';
  static const reset = 'Reset';
  static const showMore = 'Show more';
  static const showFewer = 'Show fewer';
  static const counting = 'Counting…';
  static const cable = 'Cable';
  static const advanced = 'Advanced';
  static const recent = 'Recent';
  static const favourites = 'Favourites';
  static const addExercises = 'Add exercises';
  static const custom = 'Custom';
  static const noRecent = 'No exercises from the last 30 days yet.';
  static const tryShorter = 'Try a shorter name, or check your filters.';
  static const tryShorterNoFilters = 'Try a shorter name or another spelling.';

  /// Equipment shown before "Show more", in the design's order.
  static const primaryEquipment = [
    EquipmentTag.barbell,
    EquipmentTag.dumbbell,
    EquipmentTag.cable,
    EquipmentTag.machine,
    EquipmentTag.bodyweight,
  ];

  static String filtersButton(int count) =>
      count == 0 ? AppStrings.filters : '${AppStrings.filters}, $count on';
  static String showCount(int count) =>
      'Show $count ${count == 1 ? 'exercise' : 'exercises'}';
  static String addCount(int count) => count == 0
      ? addExercises
      : 'Add $count ${count == 1 ? 'exercise' : 'exercises'}';
  static String noMatches(String query) => 'No matches for "$query"';
  static String create(String name) => 'Create "$name"';

  /// "Try a shorter name, or check your filters: Hide avoided is on."
  static String checkFilters(List<String> on) => on.isEmpty
      ? tryShorter
      : 'Try a shorter name, or check your filters: '
            '${_list(on)} ${on.length == 1 ? 'is' : 'are'} on.';

  static String _list(List<String> items) => items.length <= 1
      ? items.join()
      : '${items.take(items.length - 1).join(', ')} and ${items.last}';

  /// The search text with its first letter capitalised, as a new name.
  static String nameFromQuery(String query) {
    final text = query.trim();
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }

  static String equipment(EquipmentTag tag) => switch (tag) {
    EquipmentTag.barbell => AppStrings.filterBarbell,
    EquipmentTag.dumbbell => AppStrings.filterDumbbell,
    EquipmentTag.cable => cable,
    EquipmentTag.machine => AppStrings.filterMachine,
    EquipmentTag.bodyweight => AppStrings.filterBodyweight,
    EquipmentTag.kettlebell => AppStrings.onboardingEquipmentKettlebell,
    EquipmentTag.bands => AppStrings.onboardingEquipmentResistanceBands,
    EquipmentTag.smithMachine => AppStrings.onboardingEquipmentSmithMachine,
    EquipmentTag.pullUpBar => AppStrings.onboardingEquipmentPullUpBar,
    EquipmentTag.bench => AppStrings.onboardingEquipmentBench,
    EquipmentTag.squatRack => AppStrings.onboardingEquipmentSquatRack,
    EquipmentTag.cardioMachine => AppStrings.onboardingEquipmentCardioMachine,
    EquipmentTag.ezBar => AppStrings.onboardingEquipmentEzBar,
    EquipmentTag.bosuBall => AppStrings.onboardingEquipmentBosuBall,
    EquipmentTag.medicineBall => AppStrings.onboardingEquipmentMedicineBall,
    EquipmentTag.plate => AppStrings.onboardingEquipmentPlate,
    EquipmentTag.trx => AppStrings.onboardingEquipmentTrx,
    EquipmentTag.vitruvian => AppStrings.onboardingEquipmentVitruvian,
    EquipmentTag.other => AppStrings.onboardingEquipmentOther,
  };

  static String difficulty(ExerciseDifficulty level) => switch (level) {
    ExerciseDifficulty.novice => AppStrings.filterNovice,
    ExerciseDifficulty.beginner => AppStrings.filterBeginner,
    ExerciseDifficulty.intermediate => AppStrings.filterIntermediate,
    ExerciseDifficulty.advanced => advanced,
  };

  static String mechanicLabel(ExerciseMechanic value) =>
      CustomExerciseStrings.mechanic(value);

  /// Names of the filters that are on, for the no-results hint. [chip] is
  /// the selected quick chip's label, if any. At most three are named.
  static List<String> activeLabels(
    ExerciseFilterState filters, {
    String? chip,
  }) {
    final labels = [
      ?chip,
      for (final tag in filters.equipment) equipment(tag),
      for (final value in filters.mechanics) mechanicLabel(value),
      for (final level in filters.difficulties) difficulty(level),
      if (filters.favoritesOnly) favouritesOnly,
      if (filters.excludeSubstituted) hideAvoided,
      if (filters.customOnly) customOnly,
    ];
    if (labels.length <= 3) return labels;
    return [...labels.take(2), moreFilters(labels.length - 2)];
  }

  static String moreFilters(int count) =>
      '$count more ${count == 1 ? 'filter' : 'filters'}';
}
