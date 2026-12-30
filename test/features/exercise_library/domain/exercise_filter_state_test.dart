import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const busy = ExerciseFilterState(
    searchQuery: 'squat',
    muscleGroup: BodymapBucket.quads,
    equipment: {EquipmentTag.barbell, EquipmentTag.dumbbell},
    difficulties: {ExerciseDifficulty.novice},
    mechanics: {ExerciseMechanic.compound},
    excludeSubstituted: true,
  );

  test('counts each sheet choice', () {
    expect(busy.sheetFilterCount, 5);
    expect(const ExerciseFilterState().hasActiveFilters, isFalse);
  });

  test('resetting the sheet keeps the search and quick chip', () {
    final reset = busy.withoutSheetFilters();
    expect(reset.hasSheetFilters, isFalse);
    expect(reset.searchQuery, 'squat');
    expect(reset.muscleGroup, BodymapBucket.quads);
  });

  test('clearing filters keeps only the search', () {
    final cleared = busy.withoutFilters();
    expect(cleared.searchQuery, 'squat');
    expect(cleared.muscleGroup, isNull);
    expect(cleared.hasSheetFilters, isFalse);
  });

  test('toggle adds and removes one value', () {
    final added = ExerciseFilterState.toggle({1}, 2);
    expect(added, {1, 2});
    expect(ExerciseFilterState.toggle(added, 1), {2});
  });

  test('the hint names up to three filters', () {
    expect(
      ExerciseFilterStrings.checkFilters([ExerciseFilterStrings.hideAvoided]),
      'Try a shorter name, or check your filters: Hide avoided is on.',
    );
    final labels = ExerciseFilterStrings.activeLabels(busy, chip: 'Legs');
    expect(labels, ['Legs', 'Barbell', '4 more filters']);
    expect(
      ExerciseFilterStrings.checkFilters(labels),
      'Try a shorter name, or check your filters: '
      'Legs, Barbell and 4 more filters are on.',
    );
  });

  test('a search becomes a capitalised name', () {
    expect(
      ExerciseFilterStrings.nameFromQuery('  zercher squat '),
      'Zercher squat',
    );
    expect(ExerciseFilterStrings.addCount(0), 'Add exercises');
    expect(ExerciseFilterStrings.addCount(2), 'Add 2 exercises');
  });

  test('body-map muscles count as active and survive a sheet reset', () {
    const filters = ExerciseFilterState(
      muscles: {BodymapBucket.chest},
      favoritesOnly: true,
    );
    expect(filters.hasActiveFilters, isTrue);
    expect(filters.sheetFilterCount, 1);
    expect(filters.withoutSheetFilters().muscles, {BodymapBucket.chest});
    expect(filters.withoutFilters().muscles, isEmpty);
    expect(filters.copyWith(muscles: const {}).hasActiveFilters, isTrue);
  });
}
