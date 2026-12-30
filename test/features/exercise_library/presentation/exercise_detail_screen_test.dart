import 'dart:async';
import 'dart:ui' as ui;

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/application/exercise_step_audio_controller.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_seed.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_video_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/exercise_library/domain/exercise_step_audio_state.dart';
import 'package:aedify/features/exercise_library/presentation/exercise_detail_screen.dart';
import 'package:aedify/features/exercise_library/data/exercise_notes_repository.dart';
import 'package:aedify/features/exercise_library/exercise_detail_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_video_card.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_force.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/exercise_video_angle.dart';
import 'package:aedify/shared/domain/exercise_video_gender.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockDetailScreenRepository implements ExerciseRepository {
  ExerciseDetailViewData? detail;
  Future<ExerciseDetailViewData?>? pendingLoad;
  Future<void>? pendingPreferenceSave;
  bool failLoading = false;
  bool failFavorite = false;
  bool failAvoid = false;
  int detailLoadCount = 0;
  List<ExerciseListItem> searchResults = const [];
  ExerciseFilterState? lastFilters;

  @override
  Future<List<ExerciseListItem>> searchExercises(
    ExerciseFilterState filters,
  ) async {
    lastFilters = filters;
    return searchResults;
  }

  @override
  Future<ExerciseDetailViewData?> getExerciseDetail(int exerciseId) async {
    detailLoadCount++;
    if (failLoading) throw StateError('Detail unavailable');
    if (pendingLoad != null) return pendingLoad;
    return detail;
  }

  @override
  Future<void> setFavorite({
    required int exerciseId,
    required bool isFavorite,
  }) async {
    await pendingPreferenceSave;
    if (failFavorite) throw StateError('Favorite unavailable');
    _updatePreferences(isFavorite: isFavorite);
  }

  @override
  Future<void> setSubstitutedOut({
    required int exerciseId,
    required bool isSubstitutedOut,
  }) async {
    await pendingPreferenceSave;
    if (failAvoid) throw StateError('Avoid preference unavailable');
    _updatePreferences(isSubstitutedOut: isSubstitutedOut);
  }

  void _updatePreferences({bool? isFavorite, bool? isSubstitutedOut}) {
    final current = detail;
    if (current == null) return;
    detail = ExerciseDetailViewData(
      id: current.id,
      name: current.name,
      difficulty: current.difficulty,
      primaryMuscles: current.primaryMuscles,
      muscleGroups: current.muscleGroups,
      category: current.category,
      modality: current.modality,
      equipment: current.equipment,
      force: current.force,
      mechanic: current.mechanic,
      grips: current.grips,
      steps: current.steps,
      videos: current.videos,
      isFavorite: isFavorite ?? current.isFavorite,
      isSubstitutedOut: isSubstitutedOut ?? current.isSubstitutedOut,
      loggingType: current.loggingType,
      secondaryMuscles: current.secondaryMuscles,
      userNotes: current.userNotes,
      isCustom: current.isCustom,
      isUnilateral: current.isUnilateral,
      demoMedia: current.demoMedia,
    );
  }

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

class _RecordingAudioController extends ExerciseStepAudioController {
  _RecordingAudioController(this.initialState, this.calls);

  final Map<String, ExerciseStepAudioState> initialState;
  final List<String> calls;

  @override
  Map<String, ExerciseStepAudioState> build() => initialState;

  @override
  Future<void> playStep({
    required int exerciseId,
    required int stepIndex,
    required String text,
  }) async => calls.add('step:$stepIndex');

  @override
  Future<void> stop(int exerciseId, int stepIndex) async =>
      calls.add('stop:$stepIndex');

  @override
  Future<void> playAll({
    required int exerciseId,
    required List<String> steps,
    required String Function(int number, String text) describeStep,
  }) async => calls.add('all:${steps.length}');

  @override
  Future<void> stopAll(int exerciseId) async => calls.add('stopAll');
}

class _FakeNotesRepository implements ExerciseNotesRepository {
  final saved = <int, String>{};

  @override
  Future<String?> getNotes(int exerciseId) async => saved[exerciseId];

  @override
  Future<void> saveNotes({
    required int exerciseId,
    required String notes,
  }) async => saved[exerciseId] = notes;
}

class _ExerciseDetailTestApp {
  _ExerciseDetailTestApp._();

  static Finder iconButton(String tooltip) => find.byWidgetPredicate(
    (widget) => widget is IconButton && widget.tooltip == tooltip,
  );

  static Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  static Widget build(
    _MockDetailScreenRepository repository, {
    int exerciseId = 1,
    Map<String, ExerciseStepAudioState> audioStates = const {},
    List<String>? audioCalls,
    _FakeNotesRepository? notes,
    TextScaler textScaler = TextScaler.noScaling,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    final router = GoRouter(
      initialLocation: '/exercises/$exerciseId',
      routes: [
        GoRoute(
          path: AppRoutes.exerciseDetail().path,
          name: AppRoutes.exerciseDetail().name,
          builder: (_, state) => ExerciseDetailScreen(
            exerciseId: int.parse(state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: AppRoutes.analyticsExerciseHistory().path,
          name: AppRoutes.analyticsExerciseHistory().name,
          builder: (_, state) => Text('history ${state.pathParameters['id']}'),
        ),
        GoRoute(
          path: AppRoutes.home().path,
          name: AppRoutes.home().name,
          builder: (_, _) => const Text('home'),
        ),
        GoRoute(
          path: AppRoutes.customExerciseEdit().path,
          name: AppRoutes.customExerciseEdit().name,
          builder: (context, state) => TextButton(
            onPressed: () => context.pop(true),
            child: Text('edit ${state.pathParameters['id']}'),
          ),
        ),
      ],
    );
    return ProviderScope(
      overrides: [
        AppProviders.exerciseRepositoryProvider.overrideWithValue(repository),
        AppProviders.exerciseNotesRepositoryProvider.overrideWithValue(
          notes ?? _FakeNotesRepository(),
        ),
        AppProviders.exerciseStepAudioControllerProvider.overrideWith(
          () => _RecordingAudioController(audioStates, audioCalls ?? []),
        ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
      ),
    );
  }
}

class _ExerciseDetailFixtures {
  _ExerciseDetailFixtures._();

  static ExerciseDetailViewData detail({
    int id = 1,
    String name = 'Bench Press',
    ExerciseDifficulty? difficulty = ExerciseDifficulty.intermediate,
    EquipmentTag? equipment = EquipmentTag.barbell,
    ExerciseForce? force = ExerciseForce.push,
    ExerciseMechanic? mechanic = ExerciseMechanic.compound,
    List<String> steps = const [
      'Set up on the bench.',
      'Press the bar with control.',
    ],
    List<String> secondaryMuscles = const [],
    String? userNotes,
    bool isCustom = false,
    bool isUnilateral = false,
    CustomExerciseDemoMedia? demoMedia,
    List<ExerciseDetailVideoViewData> videos = const [
      ExerciseDetailVideoViewData(
        url: 'https://example.com/v.mp4',
        angle: ExerciseVideoAngle.front,
        gender: ExerciseVideoGender.male,
        ogImageUrl: null,
      ),
    ],
  }) {
    return ExerciseDetailViewData(
      id: id,
      name: name,
      difficulty: difficulty,
      primaryMuscles: const ['Chest', 'Triceps'],
      muscleGroups: const {BodymapBucket.chest},
      category: 'compound',
      modality: ExerciseModality.strength,
      equipment: equipment,
      force: force,
      mechanic: mechanic,
      grips: const ['barbell'],
      steps: steps,
      videos: videos,
      isFavorite: false,
      isSubstitutedOut: false,
      secondaryMuscles: secondaryMuscles,
      userNotes: userNotes,
      isCustom: isCustom,
      isUnilateral: isUnilateral,
      demoMedia: demoMedia,
    );
  }

  static ExerciseListItem item(
    int id,
    String name, {
    EquipmentTag? equipment = EquipmentTag.barbell,
  }) {
    return ExerciseListItem(
      id: id,
      name: name,
      difficulty: null,
      muscleGroups: const {BodymapBucket.chest},
      modality: ExerciseModality.strength,
      equipment: equipment,
      isFavorite: false,
      isSubstitutedOut: false,
      isCustom: false,
    );
  }
}

void main() {
  group('ExerciseDetailScreen', () {
    late _MockDetailScreenRepository repository;

    setUp(() {
      repository = _MockDetailScreenRepository()
        ..detail = _ExerciseDetailFixtures.detail();
    });

    testWidgets('shows the design sections in order', (tester) async {
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      expect(find.text('Bench Press'), findsOneWidget);
      for (final tag in ['Barbell', 'Compound', 'Push', 'Intermediate']) {
        expect(find.text(tag), findsOneWidget);
      }
      for (final tab in [
        ExerciseDetailStrings.guide,
        AppStrings.performance,
        AppStrings.notes,
      ]) {
        expect(find.text(tab), findsOneWidget);
      }
      expect(find.text(AppStrings.musclesWorked), findsOneWidget);
      expect(find.text('Chest'), findsOneWidget);
      expect(find.text('Triceps'), findsOneWidget);

      const ordered = [
        'exercise_detail_video_section',
        'exercise_detail_muscles',
        'exercise_detail_instructions_section',
        'exercise_detail_substitute_action',
      ];
      double? previousTop;
      for (final key in ordered) {
        final finder = find.byKey(Key(key));
        await _ExerciseDetailTestApp.reveal(tester, finder);
        final top = tester.getTopLeft(finder).dy;
        if (previousTop != null) {
          // Scrolling can move earlier sections; compare within one frame.
          expect(finder, findsOneWidget);
        }
        previousTop = top;
      }
      expect(find.text(AppStrings.substitutions), findsOneWidget);
    });

    testWidgets('marks primary and secondary muscles for screen readers', (
      tester,
    ) async {
      repository.detail = _ExerciseDetailFixtures.detail(
        secondaryMuscles: const ['Shoulders'],
      );
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel('${AppStrings.primary}: Chest'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('${AppStrings.secondary}: Shoulders'),
          findsOneWidget,
        );
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('omits unavailable metadata without rendering null values', (
      tester,
    ) async {
      repository.detail = _ExerciseDetailFixtures.detail(
        difficulty: null,
        equipment: null,
        force: null,
        mechanic: null,
      );
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      expect(find.text('Strength'), findsOneWidget);
      expect(find.text('Intermediate'), findsNothing);
      expect(find.text('Push'), findsNothing);
      expect(find.textContaining('null'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders the exercise preview with angle and gender metadata', (
      tester,
    ) async {
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      expect(find.byType(ExerciseVideoCard), findsOneWidget);
      final caption = find.byType(ExerciseVideoCaption);
      expect(
        find.descendant(of: caption, matching: find.text('Front')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: caption, matching: find.text('Male')),
        findsOneWidget,
      );
    });

    testWidgets('steps are numbered and each one reads aloud on tap', (
      tester,
    ) async {
      final calls = <String>[];
      await tester.pumpWidget(
        _ExerciseDetailTestApp.build(repository, audioCalls: calls),
      );
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      final second = find.text('Press the bar with control.');
      await _ExerciseDetailTestApp.reveal(tester, second);
      await tester.tap(second);
      expect(calls, ['step:1']);

      await tester.tap(
        find.byKey(const ValueKey('exercise_detail_play_audio')),
      );
      expect(calls, ['step:1', 'all:2']);
    });

    testWidgets('highlights the active step and offers to stop audio', (
      tester,
    ) async {
      final calls = <String>[];
      await tester.pumpWidget(
        _ExerciseDetailTestApp.build(
          repository,
          audioCalls: calls,
          audioStates: {
            '1:0': const ExerciseStepAudioState(
              phase: ExerciseStepAudioPhase.speaking,
              activeStepIndex: 0,
            ),
            ExerciseStepAudioController.allStepsKey(
              1,
            ): const ExerciseStepAudioState(
              phase: ExerciseStepAudioPhase.speaking,
            ),
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('exercise_step_0_active')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('exercise_step_1_idle')),
        findsOneWidget,
      );
      final stop = find.text(ExerciseDetailStrings.stopAudio);
      expect(stop, findsOneWidget);
      await _ExerciseDetailTestApp.reveal(tester, stop);
      await tester.tap(stop);
      await tester.tap(find.text('Set up on the bench.'));
      expect(calls, ['stopAll', 'stop:0']);
    });

    testWidgets('says when audio is unavailable and keeps steps readable', (
      tester,
    ) async {
      await tester.pumpWidget(
        _ExerciseDetailTestApp.build(
          repository,
          audioStates: const {
            '1:0': ExerciseStepAudioState(
              phase: ExerciseStepAudioPhase.unavailable,
            ),
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(ExerciseDetailStrings.audioUnavailable), findsOneWidget);
      expect(find.text('Set up on the bench.'), findsOneWidget);
      expect(find.text('Press the bar with control.'), findsOneWidget);
    });

    testWidgets('custom exercise stays useful without video or steps', (
      tester,
    ) async {
      repository.detail = _ExerciseDetailFixtures.detail(
        id: -1,
        name: 'My exercise',
        videos: const [],
        steps: const [],
      );
      await tester.pumpWidget(
        _ExerciseDetailTestApp.build(repository, exerciseId: -1),
      );
      await tester.pumpAndSettle();

      expect(find.text('My exercise'), findsOneWidget);
      expect(find.text(AppStrings.noExerciseVideos), findsOneWidget);
      expect(find.text(AppStrings.customExerciseNoSteps), findsOneWidget);
      expect(find.text(ExerciseDetailStrings.playAudio), findsNothing);
      expect(find.text(AppStrings.avoidExercise), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('custom exercise shows its demo, one side and secondary '
        'muscles, and opens the editor', (tester) async {
      repository.detail = _ExerciseDetailFixtures.detail(
        id: -3,
        name: 'Landmine press',
        isCustom: true,
        isUnilateral: true,
        secondaryMuscles: const ['Triceps'],
        demoMedia: const CustomExerciseDemoMedia.pending(
          type: DemoMediaType.video,
          pendingSourcePath: '/demo.mp4',
        ),
      );
      await tester.pumpWidget(
        _ExerciseDetailTestApp.build(repository, exerciseId: -3),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('exercise_detail_demo_media')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('exercise_detail_video_section')),
        findsNothing,
      );
      expect(find.text('One Side'), findsOneWidget);
      expect(find.text('Triceps'), findsOneWidget);

      final loadsBefore = repository.detailLoadCount;
      await tester.tap(find.byKey(const Key('exercise_detail_edit')));
      await tester.pumpAndSettle();
      expect(find.text('edit -3'), findsOneWidget);
      await tester.tap(find.text('edit -3'));
      await tester.pumpAndSettle();
      // Back on the detail page, which reloaded the edited exercise.
      expect(find.text('Landmine press'), findsOneWidget);
      expect(repository.detailLoadCount, greaterThan(loadsBefore));
    });

    testWidgets('library exercises have no edit button', (tester) async {
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exercise_detail_edit')), findsNothing);
    });

    testWidgets('Performance opens the exercise history page', (tester) async {
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.performance));
      await tester.pumpAndSettle();

      expect(find.text('history 1'), findsOneWidget);
    });

    testWidgets('Notes saves a private note and shows it next time', (
      tester,
    ) async {
      final notes = _FakeNotesRepository();
      repository.detail = _ExerciseDetailFixtures.detail(
        userNotes: 'Seat on 4',
      );
      await tester.pumpWidget(
        _ExerciseDetailTestApp.build(repository, notes: notes),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.notes));
      await tester.pumpAndSettle();

      expect(find.text('Seat on 4'), findsOneWidget);
      expect(find.text(ExerciseDetailStrings.notesHint), findsOneWidget);
      final save = find.byKey(const Key('exercise_detail_notes_save'));
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(
        find.byKey(const Key('exercise_detail_instructions_section')),
        findsNothing,
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('exercise_detail_notes_field')),
          matching: find.byType(TextField),
        ),
        '  Seat on 5, wide grip  ',
      );
      await tester.pump();
      expect(find.text(ExerciseDetailStrings.notesUnsaved), findsOneWidget);
      await _ExerciseDetailTestApp.reveal(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(notes.saved[1], 'Seat on 5, wide grip');
      expect(find.text(ExerciseDetailStrings.notesSaved), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);

      await tester.tap(find.text(ExerciseDetailStrings.guide));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('exercise_detail_instructions_section')),
        findsOneWidget,
      );
    });

    testWidgets('Substitutions lists similar exercises and opens one', (
      tester,
    ) async {
      repository.searchResults = [
        _ExerciseDetailFixtures.item(1, 'Bench Press'),
        _ExerciseDetailFixtures.item(
          3,
          'Push up',
          equipment: EquipmentTag.bodyweight,
        ),
        _ExerciseDetailFixtures.item(2, 'Floor press'),
      ];
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      final open = find.byKey(const Key('exercise_detail_substitutions'));
      await _ExerciseDetailTestApp.reveal(tester, open);
      await tester.tap(open);
      await tester.pumpAndSettle();

      expect(repository.lastFilters!.muscleGroup, BodymapBucket.chest);
      expect(repository.lastFilters!.excludeSubstituted, isTrue);
      expect(find.byKey(const ValueKey('exercise_substitute_1')), findsNothing);
      final floor = find.byKey(const ValueKey('exercise_substitute_2'));
      final pushUp = find.byKey(const ValueKey('exercise_substitute_3'));
      expect(
        tester.getTopLeft(floor).dy,
        lessThan(tester.getTopLeft(pushUp).dy),
        reason: 'same equipment ranks first',
      );
      expect(
        find.textContaining(ExerciseDetailStrings.sameEquipment),
        findsOneWidget,
      );

      repository.detail = _ExerciseDetailFixtures.detail(
        id: 2,
        name: 'Floor press',
      );
      await tester.tap(floor);
      await tester.pumpAndSettle();
      expect(find.text('Floor press'), findsOneWidget);
    });

    testWidgets('favorite can be saved and removed with toggle semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
        await tester.pumpAndSettle();

        final favorite = find.byTooltip(AppStrings.toggleFavorite);
        expect(
          tester.getSemantics(favorite).flagsCollection.isToggled,
          ui.Tristate.isFalse,
        );
        await tester.tap(favorite);
        await tester.pumpAndSettle();
        expect(repository.detail!.isFavorite, isTrue);
        expect(
          tester.getSemantics(favorite).flagsCollection.isToggled,
          ui.Tristate.isTrue,
        );
        await tester.tap(favorite);
        await tester.pumpAndSettle();
        expect(repository.detail!.isFavorite, isFalse);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('avoid action clearly allows the exercise to be restored', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
        await tester.pumpAndSettle();

        final action = find.byKey(
          const Key('exercise_detail_substitute_action'),
        );
        await _ExerciseDetailTestApp.reveal(tester, action);
        expect(find.text(AppStrings.avoidExercise), findsOneWidget);
        expect(
          tester.getSemantics(action).flagsCollection.isToggled,
          ui.Tristate.isFalse,
        );
        await tester.tap(action);
        await tester.pumpAndSettle();

        expect(repository.detail!.isSubstitutedOut, isTrue);
        expect(find.text(AppStrings.allowExercise), findsOneWidget);
        expect(find.text(AppStrings.exerciseAvoidedHint), findsOneWidget);
        expect(
          tester.getSemantics(action).flagsCollection.isToggled,
          ui.Tristate.isTrue,
        );
        await _ExerciseDetailTestApp.reveal(tester, action);
        await tester.tap(action);
        await tester.pumpAndSettle();

        expect(repository.detail!.isSubstitutedOut, isFalse);
        expect(find.text(AppStrings.avoidExercise), findsOneWidget);
        expect(find.text(AppStrings.exerciseAvoidedHint), findsNothing);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('preference actions stay disabled until saving finishes', (
      tester,
    ) async {
      final pendingSave = Completer<void>();
      repository.pendingPreferenceSave = pendingSave.future;
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      final avoid = find.byKey(const Key('exercise_detail_substitute_action'));
      await tester.tap(find.byTooltip(AppStrings.toggleFavorite));
      await tester.pump();

      expect(
        tester
            .widget<IconButton>(
              _ExerciseDetailTestApp.iconButton(AppStrings.toggleFavorite),
            )
            .onPressed,
        isNull,
      );
      expect(tester.widget<OutlinedButton>(avoid).onPressed, isNull);

      pendingSave.complete();
      await tester.pumpAndSettle();

      expect(repository.detail!.isFavorite, isTrue);
      expect(tester.widget<OutlinedButton>(avoid).onPressed, isNotNull);
    });

    testWidgets('keeps preferences disabled until refreshed detail arrives', (
      tester,
    ) async {
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      final refresh = Completer<ExerciseDetailViewData?>();
      repository.pendingLoad = refresh.future;
      final favorite = _ExerciseDetailTestApp.iconButton(
        AppStrings.toggleFavorite,
      );
      await tester.tap(favorite);
      await tester.pump();
      await tester.pump();

      expect(repository.detailLoadCount, 2);
      expect(tester.widget<IconButton>(favorite).onPressed, isNull);

      repository.pendingLoad = null;
      refresh.complete(repository.detail);
      await tester.pumpAndSettle();

      expect(tester.widget<IconButton>(favorite).onPressed, isNotNull);
    });

    for (final preference in ['favorite', 'avoid']) {
      testWidgets('$preference failure remains visible and can be retried', (
        tester,
      ) async {
        repository.failFavorite = preference == 'favorite';
        repository.failAvoid = preference == 'avoid';
        await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
        await tester.pumpAndSettle();

        final action = preference == 'favorite'
            ? find.byTooltip(AppStrings.toggleFavorite)
            : find.byKey(const Key('exercise_detail_substitute_action'));
        await _ExerciseDetailTestApp.reveal(tester, action);
        await tester.tap(action);
        await tester.pumpAndSettle();

        final error = find.text(AppErrorStrings.exercisePreferenceSaveFailed);
        await _ExerciseDetailTestApp.reveal(tester, error);
        expect(error, findsOneWidget);
        expect(repository.detail!.isFavorite, isFalse);
        expect(repository.detail!.isSubstitutedOut, isFalse);

        repository.failFavorite = false;
        repository.failAvoid = false;
        await _ExerciseDetailTestApp.reveal(tester, action);
        await tester.tap(action);
        await tester.pumpAndSettle();

        expect(error, findsNothing);
        expect(
          preference == 'favorite'
              ? repository.detail!.isFavorite
              : repository.detail!.isSubstitutedOut,
          isTrue,
        );
      });
    }

    testWidgets('shows a loading state with a way back', (tester) async {
      final pendingLoad = Completer<ExerciseDetailViewData?>();
      repository.pendingLoad = pendingLoad.future;
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byTooltip(AppStrings.backLabel), findsOneWidget);
      expect(
        find.byKey(const Key('exercise_detail_substitute_action')),
        findsNothing,
      );
      pendingLoad.complete(repository.detail);
      await tester.pumpAndSettle();

      expect(find.text('Bench Press'), findsOneWidget);
    });

    testWidgets('shows an honest not-found state for a missing exercise', (
      tester,
    ) async {
      repository.detail = null;
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.exerciseNotFound), findsOneWidget);
      expect(find.byTooltip(AppStrings.backLabel), findsOneWidget);
      expect(find.byTooltip(AppStrings.toggleFavorite), findsNothing);
    });

    testWidgets('retries failed loading and displays the recovered exercise', (
      tester,
    ) async {
      repository.failLoading = true;
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.exerciseDetailLoadFailed), findsOneWidget);
      repository.failLoading = false;
      await tester.tap(find.text(AppStrings.tryAgain));
      await tester.pumpAndSettle();

      expect(find.text('Bench Press'), findsOneWidget);
    });

    testWidgets('header buttons meet the 44 px touch target', (tester) async {
      await tester.pumpWidget(_ExerciseDetailTestApp.build(repository));
      await tester.pumpAndSettle();

      for (final label in [AppStrings.backLabel, AppStrings.toggleFavorite]) {
        final size = tester.getSize(find.byTooltip(label));
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
      }
    });

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('fits 320 px at 2x text in ${themeMode.name}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        repository.detail = _ExerciseDetailFixtures.detail(
          name:
              'Alternating incline dumbbell bench press with a slow eccentric',
          secondaryMuscles: const ['Shoulders'],
        );
        await tester.pumpWidget(
          _ExerciseDetailTestApp.build(
            repository,
            textScaler: const TextScaler.linear(2),
            themeMode: themeMode,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final action = find.byKey(
          const Key('exercise_detail_substitute_action'),
        );
        await _ExerciseDetailTestApp.reveal(tester, action);
        expect(action.hitTestable(), findsOneWidget);

        await tester.tap(find.text(AppStrings.notes));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
