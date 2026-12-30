import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/application/exercise_browse_providers.dart';
import 'package:aedify/features/exercise_library/data/exercise_browse_repository.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/features/workout_builder/domain/exercise_reference.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:flutter/material.dart';
import 'dart:ui' show CheckedState;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeExerciseRepository implements ExerciseRepository {
  const _FakeExerciseRepository(this.items);

  final List<ExerciseListItem> items;

  @override
  Future<List<ExerciseListItem>> searchExercises(
    ExerciseFilterState filters,
  ) async {
    final query = filters.searchQuery.toLowerCase();
    return items
        .where((item) => item.name.toLowerCase().contains(query))
        .where(
          (item) =>
              filters.muscleGroup == null ||
              item.muscleGroups.contains(filters.muscleGroup),
        )
        .where((item) => !filters.favoritesOnly || item.isFavorite)
        .where(
          (item) =>
              filters.equipment.isEmpty ||
              filters.equipment.contains(item.equipment),
        )
        .toList(growable: false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBrowseRepository implements ExerciseBrowseRepository {
  const _FakeBrowseRepository(this.recent);
  final List<int> recent;

  @override
  Future<Set<EquipmentTag>> availableEquipment() async => {
    EquipmentTag.barbell,
    EquipmentTag.kettlebell,
  };

  @override
  Future<List<int>> recentExerciseIds({required DateTime since}) async =>
      recent;

  @override
  Future<MuscleOverlap> muscleOverlap(Set<BodymapBucket> muscles) async =>
      MuscleOverlap.empty;
}

void main() {
  const items = [
    ExerciseListItem(
      id: 1,
      name: 'Bench Press',
      difficulty: null,
      muscleGroups: <BodymapBucket>{BodymapBucket.chest},
      modality: ExerciseModality.strength,
      equipment: EquipmentTag.barbell,
      isFavorite: true,
      isSubstitutedOut: false,
    ),
    ExerciseListItem(
      id: 2,
      name: 'Back Squat',
      difficulty: null,
      muscleGroups: <BodymapBucket>{BodymapBucket.quads},
      modality: ExerciseModality.strength,
      equipment: EquipmentTag.barbell,
      isFavorite: false,
      isSubstitutedOut: false,
    ),
    ExerciseListItem(
      id: 3,
      name: 'Deadlift',
      difficulty: null,
      muscleGroups: <BodymapBucket>{BodymapBucket.back},
      modality: ExerciseModality.strength,
      equipment: EquipmentTag.barbell,
      isFavorite: false,
      isSubstitutedOut: false,
    ),
    ExerciseListItem(
      id: 4,
      name: 'Kettlebell Swing',
      difficulty: null,
      muscleGroups: <BodymapBucket>{BodymapBucket.glutes},
      modality: ExerciseModality.strength,
      equipment: EquipmentTag.kettlebell,
      isFavorite: false,
      isSubstitutedOut: false,
    ),
  ];

  Future<ProviderContainer> open(
    WidgetTester tester, {
    required ValueChanged<List<ExerciseReference>> onConfirmed,
    List<int> recent = const [],
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AddExerciseBottomSheet(
                    initialSelections: const [
                      ExerciseReference(
                        exerciseId: 1,
                        name: 'Bench Press',
                        modality: 'strength',
                      ),
                    ],
                    excludedExerciseIds: const [2],
                    onSelectExercises: onConfirmed,
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.exerciseRepositoryProvider.overrideWithValue(
            const _FakeExerciseRepository(items),
          ),
          ExerciseBrowseProviders.repositoryProvider.overrideWithValue(
            _FakeBrowseRepository(recent),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(AddExerciseBottomSheet)),
    );
  }

  bool checked(WidgetTester tester, int id) =>
      tester
          .getSemantics(find.byKey(ValueKey('add_exercise_row_$id')))
          .flagsCollection
          .isChecked ==
      CheckedState.isTrue;

  Future<void> confirm(WidgetTester tester, int count) async {
    final button = find.widgetWithText(
      FilledButton,
      ExerciseFilterStrings.addCount(count),
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('restores and excludes, searches on its own, and adds', (
    tester,
  ) async {
    final confirmed = <ExerciseReference>[];
    final container = await open(tester, onConfirmed: confirmed.addAll);

    expect(find.text(ExerciseFilterStrings.addExercises), findsOneWidget);
    expect(find.text('Back Squat'), findsNothing);
    expect(checked(tester, 1), isTrue);
    expect(find.text('Chest · barbell'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('add_exercise_row_1')));
    await tester.pumpAndSettle();
    expect(checked(tester, 1), isFalse);
    final add = find.byKey(const ValueKey('add_exercise_confirm'));
    expect(tester.widget<FilledButton>(add).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('add_exercise_search')),
      'dead',
    );
    await tester.pumpAndSettle();
    expect(find.text('Bench Press'), findsNothing);
    expect(find.text('Deadlift'), findsOneWidget);
    // The Library page's search is untouched.
    expect(
      container
          .read(AppProviders.exerciseSearchControllerProvider)
          .filters
          .searchQuery,
      isEmpty,
    );

    await tester.tap(find.text('Deadlift'));
    await tester.pumpAndSettle();
    await confirm(tester, 1);
    expect(confirmed.map((exercise) => exercise.exerciseId), [3]);
  });

  testWidgets('chips show recent, favourites and a muscle group', (
    tester,
  ) async {
    await open(tester, onConfirmed: (_) {}, recent: [3, 4, 2]);

    await tester.tap(find.text(ExerciseFilterStrings.recent));
    await tester.pumpAndSettle();
    final rows = tester
        .widgetList(find.byWidgetPredicate(_isRow))
        .map((row) => row.key)
        .toList();
    // Most recent first; the excluded squat stays hidden.
    expect(rows, const [
      ValueKey('add_exercise_row_3'),
      ValueKey('add_exercise_row_4'),
    ]);

    await tester.tap(find.text(ExerciseFilterStrings.favourites));
    await tester.pumpAndSettle();
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('Deadlift'), findsNothing);

    await tester.tap(find.text(AppStrings.filterBack));
    await tester.pumpAndSettle();
    expect(find.text('Deadlift'), findsOneWidget);
    expect(find.text('Bench Press'), findsNothing);
  });

  testWidgets('recent with nothing trained explains why', (tester) async {
    await open(tester, onConfirmed: (_) {});

    await tester.tap(find.text(ExerciseFilterStrings.recent));
    await tester.pumpAndSettle();
    expect(find.text(ExerciseFilterStrings.noRecent), findsOneWidget);

    final clear = find.byKey(const ValueKey('exercise_search_clear_filters'));
    await tester.ensureVisible(clear);
    await tester.pumpAndSettle();
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(find.text('Deadlift'), findsOneWidget);
  });

  testWidgets('filter button narrows the picker only', (tester) async {
    final container = await open(tester, onConfirmed: (_) {});

    await tester.tap(find.byKey(const ValueKey('add_exercise_filters')));
    await tester.pumpAndSettle();
    expect(find.text(ExerciseFilterStrings.showCount(3)), findsOneWidget);

    await tester.tap(find.text(ExerciseFilterStrings.showMore));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('exercise_filter_equipment_kettlebell')),
    );
    await tester.pumpAndSettle();
    expect(find.text(ExerciseFilterStrings.showCount(1)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('exercise_filter_apply')));
    await tester.pumpAndSettle();

    expect(find.text('Kettlebell Swing'), findsOneWidget);
    expect(find.text('Deadlift'), findsNothing);
    expect(
      container
          .read(AppProviders.exerciseSearchControllerProvider)
          .filters
          .equipment,
      isEmpty,
    );
  });

  testWidgets('a search with no results offers to create it', (tester) async {
    await open(tester, onConfirmed: (_) {});

    await tester.enterText(
      find.byKey(const ValueKey('add_exercise_search')),
      'zercher squat',
    );
    await tester.pumpAndSettle();
    expect(
      find.text(ExerciseFilterStrings.noMatches('zercher squat')),
      findsOneWidget,
    );
    expect(
      find.text(ExerciseFilterStrings.create('Zercher squat')),
      findsOneWidget,
    );
  });
}

bool _isRow(Widget widget) =>
    widget.key is ValueKey<String> &&
    (widget.key! as ValueKey<String>).value.startsWith('add_exercise_row_');
