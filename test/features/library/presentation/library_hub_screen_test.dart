import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/features/exercise_library/application/exercise_browse_providers.dart';
import 'dart:async';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/router/bottom_nav_shell.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/application/exercise_dataset_sync_controller.dart';
import 'package:aedify/features/exercise_library/application/exercise_dataset_sync_state.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_seed.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/exercise_library/presentation/exercise_library_screen.dart';
import 'package:aedify/features/exercise_library/presentation/library_strings.dart';
import 'package:aedify/features/library/presentation/library_hub_screen.dart';
import 'package:aedify/features/programmes/application/saved_workout_library_controller.dart';
import 'package:aedify/features/programmes/application/saved_workout_library_state.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _ExerciseRepository implements ExerciseRepository {
  List<ExerciseListItem> items = _LibraryFixtures.exercises();
  final searches = <ExerciseFilterState>[];
  Completer<List<ExerciseListItem>>? pendingSearch;
  bool shouldFail = false;

  @override
  Future<List<ExerciseListItem>> searchExercises(
    ExerciseFilterState filters,
  ) async {
    searches.add(filters);
    if (shouldFail) throw StateError('Exercise search unavailable');
    final pending = pendingSearch;
    if (pending != null) return pending.future;
    return items;
  }

  @override
  Future<ExerciseDetailViewData?> getExerciseDetail(int exerciseId) async =>
      null;

  final favorites = <int, bool>{};

  @override
  Future<void> setFavorite({
    required int exerciseId,
    required bool isFavorite,
  }) async => favorites[exerciseId] = isFavorite;

  @override
  Future<void> setSubstitutedOut({
    required int exerciseId,
    required bool isSubstitutedOut,
  }) async {}

  @override
  Future<List<ExerciseListItem>> getCustomExercises() async => [];

  @override
  Future<ExerciseDetailViewData?> getCustomExerciseDetail(
    int exerciseId,
  ) async => null;

  @override
  Future<int> createCustomExercise(CustomExerciseSeed seed) async => -1;

  @override
  Future<void> updateCustomExercise({
    required int exerciseId,
    required CustomExerciseSeed seed,
  }) async {}

  @override
  Future<void> deleteCustomExercise(int exerciseId) async {}
}

class _SyncedDataset extends ExerciseDatasetSyncController {
  @override
  Future<ExerciseDatasetSyncState> build() async =>
      const ExerciseDatasetSyncState(phase: ExerciseDatasetSyncPhase.synced);
}

class _SavedWorkoutController extends SavedWorkoutLibraryController {
  List<SavedWorkoutListItem> items = _LibraryFixtures.workouts();
  bool shouldFail = false;
  int reloadCalls = 0;

  SavedWorkoutLibraryState get _loadedState => SavedWorkoutLibraryState(
    items: shouldFail ? [] : items,
    isLoading: false,
    errorCode: shouldFail ? AppErrorCodes.loadFailed : null,
    errorMessage: shouldFail ? AppStrings.workoutLibraryLoadFailed : null,
  );

  @override
  Future<SavedWorkoutLibraryState> build() async => _loadedState;

  @override
  Future<void> reload() async {
    reloadCalls++;
    state = AsyncData(_loadedState);
  }
}

class _LibraryFixtures {
  _LibraryFixtures() {
    router = GoRouter(
      initialLocation: AppRoutes.library().path,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => BottomNavShell(navigationShell: shell),
          branches: [
            for (final destination in [
              (route: AppRoutes.home(), label: 'Home fixture'),
              (route: AppRoutes.library(), label: ''),
              (route: AppRoutes.programmes(), label: 'Plan fixture'),
              (route: AppRoutes.chat(), label: 'AI fixture'),
              (route: AppRoutes.analytics(), label: 'Stats fixture'),
            ])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: destination.route.path,
                    name: destination.route.name,
                    builder: (_, _) => destination.label.isEmpty
                        ? const LibraryHubScreen()
                        : Scaffold(
                            body: Center(child: Text(destination.label)),
                          ),
                  ),
                ],
              ),
          ],
        ),
        for (final route in [
          AppRoutes.bodymap(),
          AppRoutes.customExerciseCreate(),
          AppRoutes.workoutBuilderCreate(),
          AppRoutes.exerciseDetail(),
          AppRoutes.workoutDetail(),
          AppRoutes.workoutRunnerSavedWorkout(),
          AppRoutes.workoutRunnerActive(),
          AppRoutes.workoutBuilderEdit(),
          AppRoutes.savedWorkoutLibrary(),
        ])
          GoRoute(
            path: route.path,
            name: route.name,
            builder: (context, state) => Scaffold(
              key: ValueKey('destination_${route.name}'),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      [
                        ...state.pathParameters.values,
                        ...state.uri.queryParameters.values,
                      ].join(','),
                    ),
                    FilledButton(
                      key: const ValueKey('return_to_library'),
                      onPressed: () => context.pop(true),
                      child: const Text('Return to library'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  final exerciseRepository = _ExerciseRepository();
  final workoutController = _SavedWorkoutController();
  late final GoRouter router;

  static const createAction = ValueKey('library_hub_create_action');

  static List<ExerciseListItem> exercises({int count = 1}) => [
    for (var index = 0; index < count; index++)
      ExerciseListItem(
        id: index + 1,
        name: count == 1 ? 'Bench Press' : 'Exercise ${index + 1}',
        difficulty: ExerciseDifficulty.intermediate,
        muscleGroups: const {BodymapBucket.chest},
        modality: ExerciseModality.strength,
        equipment: EquipmentTag.barbell,
        isFavorite: false,
        isSubstitutedOut: false,
        isCustom: false,
      ),
  ];

  static List<SavedWorkoutListItem> workouts({int count = 1}) => [
    for (var index = 0; index < count; index++)
      SavedWorkoutListItem(
        id: 'workout-${index + 1}',
        name: count == 1 ? 'Upper body' : 'Workout ${index + 1}',
        status: SavedWorkoutStatus.active,
        exerciseCount: 4,
        updatedAt: DateTime(2026, 10, 24),
        modalities: const ['strength'],
        focus: 'Strength',
        estimatedDurationMinutes: 45,
      ),
  ];

  Widget app({
    ThemeData? theme,
    double textScale = 1,
    bool highContrast = false,
    bool reducedMotion = false,
    double keyboardInset = 0,
  }) => ProviderScope(
    overrides: [
      AppProviders.exerciseRepositoryProvider.overrideWithValue(
        exerciseRepository,
      ),
      AppProviders.exerciseDatasetSyncControllerProvider.overrideWith(
        _SyncedDataset.new,
      ),
      AppProviders.savedWorkoutLibraryControllerProvider.overrideWith(
        () => workoutController,
      ),
      AppProviders.activeWorkoutSessionProvider.overrideWith((_) async => null),
      ExerciseBrowseProviders.availableEquipmentProvider.overrideWith(
        (_) async => {EquipmentTag.barbell, EquipmentTag.kettlebell},
      ),
    ],
    child: MaterialApp.router(
      theme: theme ?? AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          highContrast: highContrast,
          disableAnimations: reducedMotion,
          accessibleNavigation: reducedMotion,
          padding: const EdgeInsets.only(top: 24, bottom: 24),
          viewPadding: const EdgeInsets.only(top: 24, bottom: 24),
          viewInsets: EdgeInsets.only(bottom: keyboardInset),
        ),
        child: child!,
      ),
    ),
  );

  static void useSurface(WidgetTester tester, {bool compact = false}) {
    tester.view.physicalSize = compact
        ? const Size(320, 568)
        : const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  static Finder get visibleSearch => find.byType(TextField).hitTestable();

  static Finder paneScroll() => find
      .descendant(
        of: find.byType(ExerciseLibraryScreen),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      )
      .last;

  static Future<void> reachLastItem(
    WidgetTester tester, {
    required String label,
  }) async {
    await tester.scrollUntilVisible(
      find.text(label),
      300,
      scrollable: paneScroll(),
      maxScrolls: 40,
    );
    await tester.drag(paneScroll(), const Offset(0, -600));
    await tester.pumpAndSettle();
  }
}

void main() {
  Future<_LibraryFixtures> load(
    WidgetTester tester, {
    void Function(_LibraryFixtures)? setUp,
  }) async {
    _LibraryFixtures.useSurface(tester);
    final fixture = _LibraryFixtures();
    addTearDown(fixture.router.dispose);
    setUp?.call(fixture);
    await tester.pumpWidget(fixture.app());
    await tester.pumpAndSettle();
    return fixture;
  }

  testWidgets('shows the title, search, shortcuts and exercises on one page', (
    tester,
  ) async {
    await load(tester);

    expect(find.byType(AppBar), findsNothing);
    // The screen title, plus the always-visible docked tab label.
    expect(find.text(AppStrings.navLibrary).hitTestable(), findsNWidgets(2));
    expect(find.byTooltip(AppStrings.createExercise), findsOneWidget);
    expect(find.byKey(const ValueKey('create_action_fab')), findsNothing);
    expect(_LibraryFixtures.visibleSearch, findsOneWidget);
    expect(find.text(AppStrings.browseByMuscle), findsOneWidget);
    expect(find.text(LibraryStrings.templates(1)), findsOneWidget);
    expect(find.text(LibraryStrings.allExercises), findsOneWidget);
    expect(find.text(LibraryStrings.results(1)), findsOneWidget);
    expect(find.text('Bench Press').hitTestable(), findsOneWidget);
    expect(find.text('Barbell · chest · intermediate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a muscle chip names the results section', (tester) async {
    final fixture = await load(tester);
    await tester.tap(
      find.byKey(ValueKey('exercise_library_filter_${AppStrings.filterBack}')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(Wrap),
        matching: find.text(AppStrings.filterBack),
      ),
      findsOneWidget,
    );
    expect(
      fixture.exerciseRepository.searches.last.muscleGroup,
      BodymapBucket.back,
    );
  });

  testWidgets('the star saves a favourite and updates the row', (tester) async {
    final fixture = await load(tester);
    await tester.tap(find.byKey(const ValueKey('library_favorite_1')));
    await tester.pumpAndSettle();
    expect(fixture.exerciseRepository.favorites, {1: true});
    expect(find.byTooltip(LibraryStrings.removeFavourite), findsOneWidget);
  });

  testWidgets('retains exercise search across shell branches', (tester) async {
    final fixture = await load(tester);
    await tester.enterText(_LibraryFixtures.visibleSearch, 'Bench');
    await tester.pumpAndSettle();

    await tester.tap(find.byType(NavigationDestination).first);
    await tester.pumpAndSettle();
    expect(find.text('Home fixture'), findsOneWidget);
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(_LibraryFixtures.visibleSearch).controller!.text,
      'Bench',
    );
    expect(fixture.exerciseRepository.searches.last.searchQuery, 'Bench');
    expect(tester.takeException(), isNull);
  });

  testWidgets('create opens one named exercise route and refreshes results', (
    tester,
  ) async {
    final fixture = await load(tester);
    final searchesBefore = fixture.exerciseRepository.searches.length;
    final create = find.byKey(_LibraryFixtures.createAction);
    await tester.tap(create);
    await tester.tap(create, warnIfMissed: false);
    await tester.pumpAndSettle();

    final route = AppRoutes.customExerciseCreate();
    expect(
      find.byKey(ValueKey('destination_${route.name}'), skipOffstage: false),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('return_to_library')));
    await tester.pumpAndSettle();
    expect(find.byType(LibraryHubScreen), findsOneWidget);
    expect(fixture.exerciseRepository.searches.length, searchesBefore + 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens named exercise detail and returns to the list', (
    tester,
  ) async {
    await load(tester);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('destination_${AppRoutes.exerciseDetail().name}')),
      findsOneWidget,
    );
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('return_to_library')));
    await tester.pumpAndSettle();
    expect(find.text('Bench Press').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (key, route) in [
    (const ValueKey('exercise_library_bodymap'), AppRoutes.bodymap()),
    (const ValueKey('library_saved_workouts'), AppRoutes.savedWorkoutLibrary()),
  ]) {
    testWidgets('${route.name} shortcut opens its named route and returns', (
      tester,
    ) async {
      await load(tester);
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('destination_${route.name}')), findsOneWidget);
      await tester.tap(find.byKey(const Key('return_to_library')));
      await tester.pumpAndSettle();
      expect(find.text('Bench Press').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('exercise search failure retries its own data', (tester) async {
    final fixture = await load(
      tester,
      setUp: (fixture) => fixture.exerciseRepository.shouldFail = true,
    );
    expect(find.text(AppStrings.tryAgain).hitTestable(), findsOneWidget);
    fixture.exerciseRepository.shouldFail = false;
    await tester.tap(find.text(AppStrings.tryAgain).hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Bench Press').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a loading state while exercise search loads', (
    tester,
  ) async {
    _LibraryFixtures.useSurface(tester);
    final fixture = _LibraryFixtures();
    addTearDown(fixture.router.dispose);
    final pending = Completer<List<ExerciseListItem>>();
    fixture.exerciseRepository.pendingSearch = pending;
    await tester.pumpWidget(fixture.app());
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(
      find.byKey(const ValueKey('library_saved_workouts')),
      findsOneWidget,
    );
    pending.complete(_LibraryFixtures.exercises());
    await tester.pumpAndSettle();
    expect(find.text('Bench Press').hitTestable(), findsOneWidget);
  });

  testWidgets('filters sheet applies, and no results explain and recover', (
    tester,
  ) async {
    final fixture = await load(tester);
    fixture.exerciseRepository.items = [];
    await tester.enterText(_LibraryFixtures.visibleSearch, 'zercher squat');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('exercise_library_filters')));
    await tester.pumpAndSettle();
    expect(find.text(ExerciseFilterStrings.title), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('exercise_filter_hide_avoided')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('exercise_filter_apply')));
    await tester.pumpAndSettle();

    expect(fixture.exerciseRepository.searches.last.excludeSubstituted, isTrue);
    expect(
      find.bySemanticsLabel(ExerciseFilterStrings.filtersButton(1)),
      findsOneWidget,
    );
    expect(
      find.text(ExerciseFilterStrings.noMatches('zercher squat')),
      findsOneWidget,
    );
    expect(
      find.text(
        ExerciseFilterStrings.checkFilters([ExerciseFilterStrings.hideAvoided]),
      ),
      findsOneWidget,
    );

    final clear = find.byKey(const ValueKey('exercise_search_clear_filters'));
    await tester.ensureVisible(clear);
    await tester.pumpAndSettle();
    await tester.tap(clear);
    await tester.pumpAndSettle();
    final last = fixture.exerciseRepository.searches.last;
    expect(last.hasSheetFilters, isFalse);
    expect(last.searchQuery, 'zercher squat');
    expect(
      find.byKey(const ValueKey('exercise_search_clear_filters')),
      findsNothing,
    );

    final create = find.byKey(const ValueKey('exercise_search_create'));
    expect(
      find.text(ExerciseFilterStrings.create('Zercher squat')),
      findsOneWidget,
    );
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    final route = AppRoutes.customExerciseCreate();
    final page = find.byKey(ValueKey('destination_${route.name}'));
    expect(page, findsOneWidget);
    // The new exercise starts with the searched name.
    expect(
      find.descendant(of: page, matching: find.text('Zercher squat')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty library keeps its create action', (tester) async {
    await load(
      tester,
      setUp: (fixture) {
        fixture.exerciseRepository.items = [];
        fixture.workoutController.items = [];
      },
    );
    expect(find.text(AppStrings.noExercisesFound), findsOneWidget);
    expect(find.byTooltip(AppStrings.createExercise), findsOneWidget);
    expect(find.text(LibraryStrings.templates(0)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets(
      'compact ${dark ? 'dark' : 'light'} large text keeps the list clear of navigation',
      (tester) async {
        _LibraryFixtures.useSurface(tester, compact: true);
        final fixture = _LibraryFixtures();
        addTearDown(fixture.router.dispose);
        fixture.exerciseRepository.items = _LibraryFixtures.exercises(
          count: 12,
        );
        await tester.pumpWidget(
          fixture.app(
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            textScale: 2,
            highContrast: true,
            reducedMotion: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getSize(find.byKey(_LibraryFixtures.createAction)).height,
          greaterThanOrEqualTo(44),
        );
        await _LibraryFixtures.reachLastItem(tester, label: 'Exercise 12');
        final navigation = find.byKey(
          const ValueKey('bottom_navigation_surface'),
        );
        expect(
          tester.getRect(find.text('Exercise 12')).bottom,
          lessThanOrEqualTo(tester.getRect(navigation).top),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('search remains editable with the keyboard open', (tester) async {
    final fixture = await load(tester);
    await tester.enterText(_LibraryFixtures.visibleSearch, 'Bench');
    await tester.pumpWidget(fixture.app(keyboardInset: 280));
    await tester.pumpAndSettle();
    final search = _LibraryFixtures.visibleSearch;
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    expect(tester.getRect(search).bottom, lessThanOrEqualTo(844 - 280));
    await tester.enterText(search, 'Bench Press');
    await tester.pumpAndSettle();
    expect(fixture.exerciseRepository.searches.last.searchQuery, 'Bench Press');
    expect(tester.takeException(), isNull);
  });
}
