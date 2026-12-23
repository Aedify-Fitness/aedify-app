import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';

/// What the exercise list is narrowed to.
///
/// The muscle group and modality come from the quick chips; the sets and
/// switches below them come from the Filters sheet. An empty set means
/// "any". Choices inside one set widen the list (Barbell or Dumbbell);
/// different groups narrow it (Barbell and Compound).
class ExerciseFilterState {
  const ExerciseFilterState({
    this.searchQuery = '',
    this.muscleGroup,
    this.modality,
    this.equipment = const {},
    this.difficulties = const {},
    this.mechanics = const {},
    this.favoritesOnly = false,
    this.excludeSubstituted = false,
    this.customOnly = false,
  });

  final String searchQuery;
  final BodymapBucket? muscleGroup;
  final ExerciseModality? modality;
  final Set<EquipmentTag> equipment;
  final Set<ExerciseDifficulty> difficulties;
  final Set<ExerciseMechanic> mechanics;
  final bool favoritesOnly;

  /// Hides exercises the person marked as avoided.
  final bool excludeSubstituted;
  final bool customOnly;

  /// How many Filters-sheet chips are on; drives the badge on the filter
  /// button.
  int get sheetFilterCount =>
      equipment.length +
      difficulties.length +
      mechanics.length +
      (favoritesOnly ? 1 : 0) +
      (excludeSubstituted ? 1 : 0) +
      (customOnly ? 1 : 0);

  bool get hasSheetFilters => sheetFilterCount > 0;

  bool get hasActiveFilters =>
      searchQuery.isNotEmpty ||
      muscleGroup != null ||
      modality != null ||
      hasSheetFilters;

  /// Keeps the search and quick chip; drops everything the sheet sets.
  ExerciseFilterState withoutSheetFilters() => ExerciseFilterState(
    searchQuery: searchQuery,
    muscleGroup: muscleGroup,
    modality: modality,
  );

  /// Keeps the search only.
  ExerciseFilterState withoutFilters() =>
      ExerciseFilterState(searchQuery: searchQuery);

  ExerciseFilterState copyWith({
    String? searchQuery,
    BodymapBucket? muscleGroup,
    ExerciseModality? modality,
    Set<EquipmentTag>? equipment,
    Set<ExerciseDifficulty>? difficulties,
    Set<ExerciseMechanic>? mechanics,
    bool? favoritesOnly,
    bool? excludeSubstituted,
    bool? customOnly,
    bool clearMuscleGroup = false,
    bool clearModality = false,
  }) {
    return ExerciseFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      muscleGroup: clearMuscleGroup ? null : muscleGroup ?? this.muscleGroup,
      modality: clearModality ? null : modality ?? this.modality,
      equipment: equipment ?? this.equipment,
      difficulties: difficulties ?? this.difficulties,
      mechanics: mechanics ?? this.mechanics,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
      excludeSubstituted: excludeSubstituted ?? this.excludeSubstituted,
      customOnly: customOnly ?? this.customOnly,
    );
  }

  /// Returns [values] with [value] added, or removed if already there.
  static Set<T> toggle<T>(Set<T> values, T value) => values.contains(value)
      ? ({...values}..remove(value))
      : {...values, value};
}
