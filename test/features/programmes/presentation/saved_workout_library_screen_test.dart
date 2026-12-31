import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/application/list_saved_workouts_use_case.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/saved_workout_library_screen.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:aedify/features/workout_builder/data/saved_workout_repository.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_aggregate.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSavedWorkoutRepository implements SavedWorkoutRepository {
  @override
  Future<SavedWorkoutAggregate?> getSavedWorkout(String id) async => null;

  @override
  Future<List<SavedWorkoutAggregate>> listSavedWorkouts({
    String? status,
  }) async {
    return [];
  }

  @override
  Future<String> saveSavedWorkout(dynamic draft) async => '';

  @override
  Future<void> archiveSavedWorkout(String id) async {}

  @override
  Future<void> deleteSavedWorkout(String id) async {}

  @override
  Future<void> setSavedWorkoutFavorite(
    String id, {
    required bool isFavorite,
  }) async {}

  @override
  Future<void> restoreSavedWorkout(String id) async {}
}

class _FakeListUseCase implements ListSavedWorkoutsUseCase {
  _FakeListUseCase(this.items);

  final List<SavedWorkoutListItem> items;

  @override
  Future<List<SavedWorkoutListItem>> execute() async => items;
}

SavedWorkoutListItem _item(
  String id, {
  bool favourite = false,
  SavedWorkoutStatus status = SavedWorkoutStatus.active,
  String? source,
  String? style,
}) => SavedWorkoutListItem(
  id: id,
  name: 'Workout $id',
  status: status,
  exerciseCount: 4,
  updatedAt: DateTime(2026, 12, 1),
  modalities: const [],
  focus: '',
  isFavorite: favourite,
  source: source,
  trainingStyle: style,
);

Widget _wrap(Widget widget) {
  return ProviderScope(
    overrides: [
      AppProviders.savedWorkoutRepositoryProvider.overrideWith(
        (ref) => _FakeSavedWorkoutRepository(),
      ),
    ],
    child: MaterialApp(home: widget),
  );
}

void main() {
  testWidgets('shows empty state when no saved workouts', (tester) async {
    await tester.pumpWidget(_wrap(const SavedWorkoutLibraryScreen()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.noSavedWorkoutsYet), findsOneWidget);
    expect(find.text(AppStrings.noSavedWorkoutsYetHint), findsOneWidget);
  });

  testWidgets('filter chips switch between all, favourites and archived', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.savedWorkoutRepositoryProvider.overrideWith(
            (ref) => _FakeSavedWorkoutRepository(),
          ),
          AppProviders.listSavedWorkoutsUseCaseProvider.overrideWith(
            (ref) => _FakeListUseCase([
              _item(
                'a',
                favourite: true,
                source: 'ai_generated',
                style: 'strength_hypertrophy',
              ),
              _item('b'),
              _item('c', status: SavedWorkoutStatus.archived),
            ]),
          ),
        ],
        child: const MaterialApp(home: SavedWorkoutLibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Workout a'), findsOneWidget);
    expect(find.text('Workout b'), findsOneWidget);
    expect(find.text('Workout c'), findsNothing);
    expect(find.text('Strength + Hypertrophy'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('saved_workout_filter_favourites')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Workout a'), findsOneWidget);
    expect(find.text('Workout b'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('saved_workout_filter_archived')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Workout c'), findsOneWidget);
    expect(find.text('Workout a'), findsNothing);
    expect(find.text(PlanStrings.archived), findsWidgets);

    for (final (filter, shown, hidden) in [
      ('aiGenerated', 'Workout a', 'Workout b'),
      ('custom', 'Workout b', 'Workout a'),
    ]) {
      await tester.tap(find.byKey(ValueKey('saved_workout_filter_$filter')));
      await tester.pumpAndSettle();
      expect(find.text(shown), findsOneWidget);
      expect(find.text(hidden), findsNothing);
      expect(find.text('Workout c'), findsNothing);
    }
  });

  testWidgets('empty favourites filter explains how to add one', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.savedWorkoutRepositoryProvider.overrideWith(
            (ref) => _FakeSavedWorkoutRepository(),
          ),
          AppProviders.listSavedWorkoutsUseCaseProvider.overrideWith(
            (ref) => _FakeListUseCase([_item('b')]),
          ),
        ],
        child: const MaterialApp(home: SavedWorkoutLibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('saved_workout_filter_favourites')),
    );
    await tester.pumpAndSettle();
    expect(find.text(PlanStrings.noFavouritesYet), findsOneWidget);
    expect(find.text(PlanStrings.noFavouritesHint), findsOneWidget);
  });
}
