import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import '../../../app/m3/fake_m3_dependencies.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/features/programmes/domain/programme_training_block_draft.dart';
import 'package:aedify/features/workout_builder/application/load_workout_draft_use_case.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/features/workout_builder/data/saved_workout_repository.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_aggregate.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_draft.dart';
import 'package:aedify/features/workout_builder/domain/exercise_reference.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_screen.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/programmes/application/list_saved_workouts_use_case.dart';
import 'package:aedify/features/programmes/application/list_programmes_use_case.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/domain/programme_exercise_draft.dart';
import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/features/programmes/presentation/widgets/template_reassignment_bottom_sheet.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:aedify/features/programmes/application/load_programme_builder_draft_use_case.dart';
import 'package:aedify/features/programmes/application/programme_builder_mode.dart';
import 'package:aedify/features/programmes/application/save_programme_builder_draft_use_case.dart';
import 'package:aedify/features/programmes/domain/programme_builder_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_template_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_week_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_workout_slot_draft.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_screen.dart';
import 'package:aedify/shared/components/app_toggle_pill.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/creation_method.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/domain/workout_source.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_builder_details_page.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_set_grid.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/features/programmes/data/programme_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Fixtures {
  _Fixtures._();
  static ProgrammeBuilderDraft draft({bool assigned = false}) =>
      ProgrammeBuilderDraft(
        id: 'programme',
        name: assigned ? 'Training Programme' : '',
        source: WorkoutSource.manual,
        creationMethod: CreationMethod.manual,
        status: ProgramStatus.inactive,
        goalTags: const {GoalTag.increaseStrength},
        templates: const [],
        trainingBlocks: assigned
            ? const [
                ProgrammeTrainingBlockDraft(
                  id: 'base-block',
                  name: 'Base',
                  weekCount: 1,
                ),
              ]
            : const [],
        weeks: assigned
            ? [
                const ProgrammeBuilderWeekDraft(
                  id: 'week',
                  weekNumber: 1,
                  slots: [
                    ProgrammeBuilderWorkoutSlotDraft(
                      slotIndex: 0,
                      scheduledDayIndex: 0,
                      scheduledDay: TrainingDay.monday,
                      template: ProgrammeBuilderTemplateDraft(
                        id: 'push',
                        templateKey: 'push',
                        name: 'Push Day',
                        exercises: [
                          ProgrammeExerciseDraft(
                            id: 'exercise',
                            exerciseId: 1,
                            sortOrder: 0,
                            sets: [
                              SetPrescriptionDraft(
                                id: 'set',
                                setIndex: 0,
                                setType: SetType.working,
                                prescribedRepsExact: 8,
                                prescribedWeightKg: 30,
                                restSeconds: 60,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ]
            : [],
      );
  static ProgrammeBuilderDraft workouts() {
    final draft = _Fixtures.draft(assigned: true);
    final base = draft.weeks!.first.slots!.first.template!;
    final push = base.copyWith(
      exercises: [
        base.exercises.first.copyWith(exerciseRef: 'Bench Press'),
        base.exercises.first.copyWith(
          id: 'fly',
          exerciseId: 2,
          exerciseRef: 'Cable Fly',
          sortOrder: 1,
        ),
      ],
    );
    final pull = base.copyWith(
      id: 'pull',
      templateKey: 'pull',
      name: 'Pull Day',
      exercises: [
        base.exercises.first.copyWith(
          id: 'row',
          exerciseId: 3,
          exerciseRef: 'Cable Row',
        ),
      ],
    );
    return draft.copyWith(
      weeks: [
        draft.weeks!.first.copyWith(
          slots: [
            draft.weeks!.first.slots!.first.copyWith(template: push),
            ProgrammeBuilderWorkoutSlotDraft(
              slotIndex: 1,
              scheduledDayIndex: 2,
              scheduledDay: TrainingDay.wednesday,
              template: pull,
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _openActiveEdit(WidgetTester tester, _Harness harness) async {
  addTearDown(harness.router.dispose);
  await tester.pumpWidget(harness.app());
  await tester.pumpAndSettle();
  expect(find.text(DialogStrings.activeProgramTitle), findsOneWidget);
}

class _Load implements LoadProgrammeBuilderDraftUseCase {
  _Load(this.draft);
  final ProgrammeBuilderDraft draft;
  @override
  Future<ProgrammeBuilderDraft> createEmptyDraft() async => draft;
  @override
  Future<ProgrammeBuilderDraft> loadForEdit(String id) async => draft;
  @override
  Future<ProgrammeBuilderDraft> loadDuplicate(String id) async => draft;
}

class _Save implements SaveProgrammeBuilderDraftUseCase {
  int calls = 0;
  bool shouldThrow = false;
  ProgrammeBuilderDraft? lastDraft;
  @override
  Future<String> save(ProgrammeBuilderDraft draft) async {
    calls++;
    lastDraft = draft;
    if (shouldThrow) throw StateError('Save failed');
    return draft.id;
  }
}

class _Workouts implements ListSavedWorkoutsUseCase {
  @override
  Future<List<SavedWorkoutListItem>> execute() async => [];
}

class _Programmes implements ListProgrammesUseCase {
  final items = <ProgrammeListItem>[];

  @override
  Future<List<ProgrammeListItem>> execute() async => [...items];
}

/// Records activations and reflects them in [_Programmes].
class _ProgrammeRepository extends Fake implements ProgrammeRepository {
  _ProgrammeRepository(this.programmes);

  final _Programmes programmes;
  final activated = <String>[];

  @override
  Future<void> activateProgramme(String id) async {
    activated.add(id);
    final updated = [
      for (final item in programmes.items)
        ProgrammeListItem(
          id: item.id,
          name: item.name,
          status: item.status,
          active: false,
          weeksTotal: item.weeksTotal,
          daysPerWeek: item.daysPerWeek,
          updatedAt: item.updatedAt,
        ),
      ProgrammeListItem(
        id: id,
        name: 'Training Programme',
        status: ProgramStatus.active,
        active: true,
        weeksTotal: 1,
        daysPerWeek: 1,
        updatedAt: DateTime(2026, 12, 1),
      ),
    ];
    programmes.items
      ..clear()
      ..addAll(updated);
  }
}

class _ProgrammeWorkoutRepository implements SavedWorkoutRepository {
  int saveCalls = 0;
  @override
  Future<SavedWorkoutAggregate?> getSavedWorkout(String id) async => null;
  @override
  Future<List<SavedWorkoutAggregate>> listSavedWorkouts({
    String? status,
  }) async => [];
  @override
  Future<String> saveSavedWorkout(SavedWorkoutDraft draft) async {
    saveCalls++;
    return 'unexpected-library-save';
  }

  @override
  Future<void> archiveSavedWorkout(String id) async {}

  @override
  Future<void> setSavedWorkoutFavorite(
    String id, {
    required bool isFavorite,
  }) async {}

  @override
  Future<void> restoreSavedWorkout(String id) async {}
  @override
  Future<void> deleteSavedWorkout(String id) async {}
}

class _Harness {
  _Harness({
    ProgrammeBuilderDraft? draft,
    this.dark = false,
    this.scale = 1,
    this.edit = false,
    this.focus,
  }) : load = _Load(draft ?? _Fixtures.draft());
  final programmes = _Programmes();
  late final programmeRepository = _ProgrammeRepository(programmes);
  final _Load load;
  final save = _Save();
  final workouts = _ProgrammeWorkoutRepository();
  final profile = FakeProfileRepository();
  final bool dark;
  final double scale;

  /// Opens the builder in edit mode for programme 'programme'.
  final bool edit;

  /// Where edit mode opens, as the calendar's Select day passes it.
  final ProgrammeBuilderFocus? focus;
  late final router = GoRouter(
    initialLocation: '/builder',
    routes: [
      GoRoute(
        path: AppRoutes.programmeWorkoutBuilderCreate().path,
        name: AppRoutes.programmeWorkoutBuilderCreate().name,
        builder: (_, _) => const WorkoutBuilderScreen.programmeTemplate(),
      ),
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('Library')),
        routes: [
          GoRoute(
            path: 'builder',
            builder: (_, _) => edit
                ? ProgrammeBuilderScreen.edit(
                    programmeId: 'programme',
                    focus: focus,
                  )
                : ProgrammeBuilderScreen.create(),
          ),
        ],
      ),
    ],
  );
  Widget app() => ProviderScope(
    overrides: [
      AppProviders.profileRepositoryProvider.overrideWithValue(profile),
      AppProviders.savedWorkoutRepositoryProvider.overrideWithValue(workouts),
      AppProviders.loadWorkoutDraftUseCaseProvider.overrideWithValue(
        LoadWorkoutDraftUseCase(savedWorkoutRepository: workouts),
      ),
      AppProviders.exerciseDetailControllerProvider.overrideWith(
        (ref, id) async => null,
      ),
      AppProviders.listSavedWorkoutsUseCaseProvider.overrideWithValue(
        _Workouts(),
      ),
      AppProviders.listProgrammesUseCaseProvider.overrideWithValue(programmes),
      AppProviders.programmeRepositoryProvider.overrideWithValue(
        programmeRepository,
      ),
      AppProviders.loadProgrammeBuilderDraftUseCaseProvider.overrideWithValue(
        load,
      ),
      AppProviders.saveProgrammeBuilderDraftUseCaseProvider.overrideWithValue(
        save,
      ),
    ],
    child: MaterialApp.router(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
    ),
  );
  static const argument = (
    mode: ProgrammeBuilderMode.create,
    programmeId: null,
  );
  ProviderContainer container(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(ProgrammeBuilderScreen)),
  );
  ProgrammeBuilderDraft current(WidgetTester tester) => container(tester)
      .read(AppProviders.programmeBuilderControllerProvider(argument))
      .requireValue
      .draft;
}

class _Driver {
  _Driver._();

  static void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  static Future<void> load(WidgetTester tester, _Harness harness) async {
    addTearDown(harness.router.dispose);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
  }

  static Future<void> createTemplateFromMonday(WidgetTester tester) async {
    await openDay(tester, 0, 'monday');
    await tapKey(tester, 'programme_day_slot_0');
    await tester.tap(
      find.descendant(
        of: find.byType(TemplateReassignmentBottomSheet),
        matching: find.text(AppStrings.createTemplate),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutBuilderScreen), findsOneWidget);
  }

  static final Finder back = find.byKey(const ValueKey('app_page_back'));

  static FilledButton nextButton(WidgetTester tester) =>
      tester.widget<FilledButton>(
        find.byKey(const ValueKey('programme_builder_next')),
      );

  static Finder dialogText(String text) =>
      find.descendant(of: find.byType(AppDialog), matching: find.text(text));

  static Future<void> tapFinder(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  static Future<void> tapKey(WidgetTester tester, String key) =>
      tapFinder(tester, find.byKey(ValueKey(key)));

  static Future<void> step(WidgetTester tester, int index) =>
      tapKey(tester, 'programme_step_$index');

  /// Opens the schedule day sheet for [day] of the week at [weekIndex].
  static Future<void> openDay(WidgetTester tester, int weekIndex, String day) =>
      tapKey(tester, 'programme_schedule_${weekIndex}_$day');

  /// Makes [day] a training day (no workout yet) or a rest day.
  static Future<void> setTrainingDay(
    WidgetTester tester,
    int weekIndex,
    String day, {
    required bool training,
  }) async {
    await openDay(tester, weekIndex, day);
    await tapKey(
      tester,
      training ? 'programme_day_training' : 'programme_day_rest',
    );
  }

  static bool repeated(WidgetTester tester) => tester
      .widget<AppTogglePill>(
        find.byKey(const ValueKey('programme_repeat_selected_workout')),
      )
      .value;

  static Future<void> closeSheet(WidgetTester tester) async {
    await tester.tap(find.byTooltip(AppStrings.close).last);
    await tester.pumpAndSettle();
  }

  static Set<TrainingDay> blockDays(_Harness harness, WidgetTester tester) =>
      harness.current(tester).trainingBlocks.single.trainingDays.toSet();

  static Future<void> authorProgrammeWorkout(
    WidgetTester tester,
    String name,
  ) async {
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.workoutNameHint),
      name,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkoutBuilderScreen)),
    );
    final provider = AppProviders.workoutBuilderControllerProvider((
      mode: WorkoutBuilderMode.programmeTemplate,
      savedWorkoutId: null,
    ));
    final controller = container.read(provider.notifier);
    await controller.addExercise(
      const ExerciseReference(
        exerciseId: 100,
        name: 'Cable Row',
        modality: 'strength',
      ),
    );
    final exercise = container
        .read(provider)
        .requireValue
        .draft
        .exercises
        .single;
    final set = exercise.sets.single;
    await controller.updateSet(
      exerciseDraftId: exercise.id,
      setId: set.id,
      prescription: set.copyWith(
        prescribedRepsExact: 12,
        prescribedWeightKg: 25,
        restSeconds: 90,
      ),
    );
    await controller.updateExerciseNotes(exercise.id, 'Smooth repetitions');
    await tester.pumpAndSettle();
  }

  static Future<void> saveTemplate(WidgetTester tester) async {
    final save = find.text(AppStrings.saveTemplate);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
  }

  static Future<void> openSchedule(WidgetTester tester) async {
    await next(tester);
    await next(tester);
  }

  static Future<void> openWorkouts(WidgetTester tester) async {
    await openSchedule(tester);
    await next(tester);
  }

  static Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('programme_builder_next')));
    await tester.pumpAndSettle();
  }
}

void main() {
  group('publishing a draft programme', () {
    _Harness draftHarness() => _Harness(
      draft: _Fixtures.draft(
        assigned: true,
      ).copyWith(status: ProgramStatus.draft),
    );

    Future<void> openPublish(WidgetTester tester, _Harness harness) async {
      _Driver.viewport(tester, const Size(390, 1000));
      await _Driver.load(tester, harness);
      await _Driver.step(tester, 4);
      await _Driver.tapKey(tester, 'programme_builder_publish');
    }

    testWidgets('asks before saving, and dismissing saves nothing', (
      tester,
    ) async {
      final harness = draftHarness();
      await openPublish(tester, harness);
      expect(find.text(DialogStrings.readyToPublishTitle), findsOneWidget);
      expect(
        find.text(
          DialogStrings.readyToPublishMessage(
            programName: 'Training Programme',
          ),
        ),
        findsOneWidget,
      );
      expect(harness.save.calls, 0);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(harness.save.calls, 0);
      expect(find.byType(ProgrammeBuilderScreen), findsOneWidget);
    });

    testWidgets('Publish only saves without activating', (tester) async {
      final harness = draftHarness();
      await openPublish(tester, harness);
      await _Driver.tapKey(tester, 'programme_publish_only');
      expect(harness.save.calls, 1);
      expect(harness.save.lastDraft!.status, ProgramStatus.inactive);
      expect(harness.programmeRepository.activated, isEmpty);
      expect(find.text(AppStrings.programmeSaved), findsOneWidget);
    });

    testWidgets('Publish and make active activates the saved programme', (
      tester,
    ) async {
      final harness = draftHarness();
      await openPublish(tester, harness);
      await _Driver.tapKey(tester, 'programme_publish_activate');
      expect(harness.save.calls, 1);
      expect(harness.programmeRepository.activated, ['programme']);
      expect(find.text(AppStrings.programmeActivated), findsOneWidget);
    });

    testWidgets('names the programme that stops being active', (tester) async {
      final harness = draftHarness();
      harness.programmes.items.add(
        ProgrammeListItem(
          id: 'current',
          name: 'Current plan',
          status: ProgramStatus.active,
          active: true,
          weeksTotal: 4,
          daysPerWeek: 3,
          updatedAt: DateTime(2026, 11, 1),
        ),
      );
      await openPublish(tester, harness);
      expect(
        find.text(
          DialogStrings.readyToPublishMessage(
            programName: 'Training Programme',
            currentActiveName: 'Current plan',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('an invalid draft shows its errors instead of asking', (
      tester,
    ) async {
      final harness = _Harness(
        draft: _Fixtures.draft(
          assigned: true,
        ).copyWith(status: ProgramStatus.draft, name: ''),
      );
      _Driver.viewport(tester, const Size(390, 1000));
      await _Driver.load(tester, harness);
      final container = harness.container(tester);
      final controller = container.read(
        AppProviders.programmeBuilderControllerProvider(
          _Harness.argument,
        ).notifier,
      );
      expect(controller.checkPublishable(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text(DialogStrings.readyToPublishTitle), findsNothing);
      expect(
        container
            .read(
              AppProviders.programmeBuilderControllerProvider(
                _Harness.argument,
              ),
            )
            .requireValue
            .hasValidationErrors,
        isTrue,
      );
    });
  });

  group('editing the active programme', () {
    testWidgets('a focus opens Define workouts at that day', (tester) async {
      final harness = _Harness(
        edit: true,
        focus: (weekNumber: 1, dayIndex: 0),
        draft: _Fixtures.draft(assigned: true),
      );
      addTearDown(harness.router.dispose);
      await tester.pumpWidget(harness.app());
      await tester.pumpAndSettle();
      expect(find.text(ProgrammeBuilderStrings.workoutsTitle), findsOneWidget);
      expect(find.textContaining('Push Day'), findsWidgets);
    });

    testWidgets('a focus past the last week stays on Details', (tester) async {
      final harness = _Harness(
        edit: true,
        focus: (weekNumber: 9, dayIndex: 0),
        draft: _Fixtures.draft(assigned: true),
      );
      addTearDown(harness.router.dispose);
      await tester.pumpWidget(harness.app());
      await tester.pumpAndSettle();
      expect(find.text(ProgrammeBuilderStrings.workoutsTitle), findsNothing);
    });

    testWidgets('Continue editing keeps the builder open', (tester) async {
      final harness = _Harness(
        edit: true,
        draft: _Fixtures.draft(assigned: true).copyWith(active: true),
      );
      await _openActiveEdit(tester, harness);
      await tester.tap(find.text(DialogStrings.continueEditing));
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeBuilderScreen), findsOneWidget);
    });

    testWidgets('Cancel leaves the builder', (tester) async {
      final harness = _Harness(
        edit: true,
        draft: _Fixtures.draft(assigned: true).copyWith(active: true),
      );
      await _openActiveEdit(tester, harness);
      await tester.tap(_Driver.dialogText(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeBuilderScreen), findsNothing);
      expect(find.text('Library'), findsOneWidget);
    });
  });

  testWidgets(
    'day-card repetition confirms once and hides when the weekday matches across the block',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final original = _Fixtures.draft(assigned: true);
      final week = original.weeks!.single;
      final other = week.slots!.single.copyWith(
        template: week.slots!.single.template!.copyWith(
          name: 'Different workout',
        ),
      );
      final harness = _Harness(
        draft: original.copyWith(
          trainingBlocks: const [
            ProgrammeTrainingBlockDraft(id: 'base', name: 'Base', weekCount: 2),
          ],
          weeks: [
            week,
            week.copyWith(id: 'week-2', weekNumber: 2, slots: [other]),
          ],
        ),
      );
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      await _Driver.openDay(tester, 0, 'monday');
      final repeat = find.byKey(const ValueKey('programme_day_repeat_0'));
      await _Driver.tapFinder(tester, repeat);
      expect(find.byType(AppDialog), findsOneWidget);
      final before = harness.current(tester);
      await tester.tap(find.text(AppStrings.programmeCustomDay));
      await tester.pumpAndSettle();
      expect(harness.current(tester), same(before));
      await _Driver.openDay(tester, 0, 'monday');
      expect(repeat, findsOneWidget);
      await _Driver.tapFinder(tester, repeat);
      await tester.tap(
        find.widgetWithText(FilledButton, AppStrings.programmeRepeatInBlock),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      await _Driver.openDay(tester, 0, 'monday');
      expect(repeat, findsNothing);
      await _Driver.closeSheet(tester);
      final provider = AppProviders.programmeBuilderControllerProvider(
        _Harness.argument,
      );
      final source = harness
          .current(tester)
          .weeks!
          .first
          .slots!
          .single
          .template!;
      harness
          .container(tester)
          .read(provider.notifier)
          .updateTemplateExercise(
            source.id,
            source.exercises.first.copyWith(notes: 'Custom now'),
          );
      await tester.pumpAndSettle();
      await _Driver.openDay(tester, 0, 'monday');
      expect(repeat, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final dark in [false, true]) {
    testWidgets(
      'repeat scope picker and direct action fit 320px at 2x text: dark=$dark',
      (tester) async {
        _Driver.viewport(tester, const Size(320, 844));
        final original = _Fixtures.draft(assigned: true);
        final week = original.weeks!.single;
        final harness = _Harness(
          dark: dark,
          scale: 2,
          draft: original.copyWith(
            trainingBlocks: const [
              ProgrammeTrainingBlockDraft(
                id: 'base',
                name: 'Base',
                weekCount: 2,
              ),
            ],
            weeks: [
              week,
              week.copyWith(
                id: 'week-2',
                weekNumber: 2,
                slots: [
                  week.slots!.single.copyWith(
                    template: week.slots!.single.template!.copyWith(
                      name: 'Different workout',
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
        await _Driver.load(tester, harness);
        await _Driver.openSchedule(tester);
        await _Driver.openDay(tester, 0, 'monday');
        expect(tester.takeException(), isNull);
        await _Driver.tapKey(tester, 'programme_day_slot_0');
        final scope = find.widgetWithText(
          ChoiceChip,
          AppStrings.programmeRepeatInBlock,
        );
        await tester.ensureVisible(scope);
        await tester.tap(scope);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip(AppStrings.close));
        await tester.pumpAndSettle();
        await _Driver.next(tester);
        final repeat = find.byKey(
          const ValueKey('programme_repeat_selected_workout'),
        );
        await tester.ensureVisible(repeat);
        await tester.tap(repeat);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(AppDialog), findsNothing);
        expect(_Driver.repeated(tester), isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'workout scope copies a weekday in its block from both schedule and Define Workouts',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final original = _Fixtures.draft(assigned: true);
      final week = original.weeks!.single;
      final draft = original.copyWith(
        trainingBlocks: const [
          ProgrammeTrainingBlockDraft(id: 'base', name: 'Base', weekCount: 2),
          ProgrammeTrainingBlockDraft(id: 'peak', name: 'Peak', weekCount: 1),
        ],
        weeks: [
          week,
          week.copyWith(id: 'week-2', weekNumber: 2),
          week.copyWith(id: 'week-3', weekNumber: 3),
        ],
      );
      final harness = _Harness(draft: draft);
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      await _Driver.openDay(tester, 0, 'monday');
      await _Driver.tapKey(tester, 'programme_day_slot_0');
      expect(
        tester
            .widget<ChoiceChip>(
              find.widgetWithText(ChoiceChip, AppStrings.programmeCustomDay),
            )
            .selected,
        isTrue,
      );
      await tester.tap(
        find.widgetWithText(ChoiceChip, AppStrings.programmeRepeatInBlock),
      );
      final choose = find.descendant(
        of: find.byType(TemplateReassignmentBottomSheet),
        matching: find.text('Push Day'),
      );
      await tester.ensureVisible(choose);
      final before = harness.current(tester);
      await tester.tap(choose);
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      await _Driver.openDay(tester, 0, 'monday');
      expect(
        find.byKey(const ValueKey('programme_day_repeat_0')),
        findsNothing,
      );
      await _Driver.closeSheet(tester);
      final after = harness.current(tester);
      expect(
        after.weeks![1].slots!.single.template!.id,
        isNot(before.weeks![1].slots!.single.template!.id),
      );
      expect(after.weeks![2], same(before.weeks![2]));
      await _Driver.next(tester);
      final repeat = find.byKey(
        const ValueKey('programme_repeat_selected_workout'),
      );
      expect(_Driver.repeated(tester), isTrue);
      final source = harness
          .current(tester)
          .weeks!
          .first
          .slots!
          .single
          .template!;
      harness
          .container(tester)
          .read(
            AppProviders.programmeBuilderControllerProvider(
              _Harness.argument,
            ).notifier,
          )
          .updateTemplateExercise(
            source.id,
            source.exercises.first.copyWith(notes: 'Custom afterwards'),
          );
      await tester.pumpAndSettle();
      expect(_Driver.repeated(tester), isFalse);
      await tester.ensureVisible(repeat);
      final beforeDirectRepeat = harness.current(tester);
      await tester.tap(repeat);
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      expect(_Driver.repeated(tester), isTrue);
      final directRepeat = harness.current(tester);
      expect(
        directRepeat.weeks![1].slots!.single.template!.id,
        isNot(after.weeks![1].slots!.single.template!.id),
      );
      expect(directRepeat.weeks![2], same(beforeDirectRepeat.weeks![2]));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'new programme visibly preselects profile workout days and allows changing them',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(
        draft: _Fixtures.draft().copyWith(name: 'New programme'),
      );
      await harness.profile.saveProfile(
        const ProfileEditDraft(
          trainingDays: [TrainingDay.tuesday, TrainingDay.thursday],
        ),
      );
      await _Driver.load(tester, harness);
      await _Driver.next(tester);
      final add = find.byKey(const ValueKey('programme_add_training_block'));
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      final blockId = harness.current(tester).trainingBlocks.single.id;
      expect(_Driver.blockDays(harness, tester), {
        TrainingDay.tuesday,
        TrainingDay.thursday,
      });
      await _Driver.tapKey(tester, 'training_block_day_${blockId}_tuesday');
      expect(_Driver.blockDays(harness, tester), {TrainingDay.thursday});
      expect(
        harness
            .current(tester)
            .weeks!
            .every(
              (week) => week.slots!.single.scheduledDay == TrainingDay.thursday,
            ),
        isTrue,
      );
      expect((await harness.profile.getProfile())!.trainingDays, [
        TrainingDay.tuesday,
        TrainingDay.thursday,
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'block training days are optional and weeks remain editable independently',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      final controller = harness
          .container(tester)
          .read(
            AppProviders.programmeBuilderControllerProvider(
              _Harness.argument,
            ).notifier,
          );
      controller.resizeWeeks(2);
      await tester.pumpAndSettle();
      await _Driver.next(tester);
      final blockId = harness.current(tester).trainingBlocks.single.id;
      final next = find.byKey(const ValueKey('programme_builder_next'));
      expect(
        harness.current(tester).trainingBlocks.single.trainingDays,
        isEmpty,
      );
      expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
      final friday = find.byKey(
        ValueKey('training_block_day_${blockId}_friday'),
      );
      await _Driver.tapFinder(tester, friday);
      expect(_Driver.blockDays(harness, tester), {TrainingDay.friday});
      expect(
        harness
            .current(tester)
            .weeks!
            .every(
              (week) => week.slots!.any((slot) => slot.scheduledDayIndex == 4),
            ),
        isTrue,
      );
      await _Driver.next(tester);
      await _Driver.setTrainingDay(tester, 0, 'friday', training: false);
      expect(
        harness
            .current(tester)
            .weeks!
            .first
            .slots!
            .map((slot) => slot.scheduledDayIndex),
        [0],
      );
      expect(
        harness
            .current(tester)
            .weeks!
            .last
            .slots!
            .map((slot) => slot.scheduledDayIndex),
        [0, 4],
      );
      await _Driver.step(tester, 1);
      expect(friday, findsOneWidget);
      expect(_Driver.blockDays(harness, tester), {TrainingDay.friday});
      await _Driver.tapKey(tester, 'training_block_day_${blockId}_wednesday');
      expect(
        harness
            .current(tester)
            .weeks!
            .first
            .slots!
            .map((slot) => slot.scheduledDayIndex),
        [0, 2],
      );
      expect(
        harness
            .current(tester)
            .weeks!
            .last
            .slots!
            .map((slot) => slot.scheduledDayIndex),
        [0, 4, 2],
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('removing an assigned block day asks before clearing workouts', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness(draft: _Fixtures.draft(assigned: true));
    await _Driver.load(tester, harness);
    final controller = harness
        .container(tester)
        .read(
          AppProviders.programmeBuilderControllerProvider(
            _Harness.argument,
          ).notifier,
        );
    controller.setBlockTrainingDay('base-block', TrainingDay.monday, true);
    await tester.pumpAndSettle();
    await _Driver.next(tester);
    final monday = find.byKey(
      const ValueKey('training_block_day_base-block_monday'),
    );
    await tester.ensureVisible(monday);
    await tester.tap(monday);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.removeBlockTrainingDay), findsOneWidget);
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();
    expect(
      harness.current(tester).weeks!.single.slots!.single.template,
      isNotNull,
    );
    expect(_Driver.blockDays(harness, tester), {TrainingDay.monday});
    await tester.tap(monday);
    await tester.pumpAndSettle();
    await tester.tap(find.text(DialogStrings.removeDay));
    await tester.pumpAndSettle();
    expect(harness.current(tester).weeks!.single.slots, isEmpty);
    expect(harness.current(tester).trainingBlocks.single.trainingDays, isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets(
      'training block cards fit a small phone at 2x text: dark=$dark',
      (tester) async {
        _Driver.viewport(tester, const Size(320, 844));
        final harness = _Harness(
          draft: _Fixtures.draft(assigned: true),
          dark: dark,
          scale: 2,
        );
        await _Driver.load(tester, harness);
        await _Driver.next(tester);
        final blockId = harness.current(tester).trainingBlocks.single.id;
        final increase = find.byKey(
          ValueKey('training_block_increase_$blockId'),
        );
        await tester.ensureVisible(increase);
        await tester.tap(increase);
        await tester.pumpAndSettle();
        expect(harness.current(tester).trainingBlocks.single.weekCount, 2);
        final notes = find.byKey(ValueKey('training_block_notes_$blockId'));
        await tester.ensureVisible(notes);
        await tester.enterText(
          notes,
          'Progress gradually with controlled repetitions',
        );
        await tester.pumpAndSettle();
        expect(
          harness.current(tester).trainingBlocks.single.progressionNotes,
          'Progress gradually with controlled repetitions',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'five step flow edits training blocks before schedule, workouts and review',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      await _Driver.next(tester);
      expect(find.text(ProgrammeBuilderStrings.blocksTitle), findsOneWidget);
      expect(find.text(ProgrammeBuilderStrings.nextSchedule), findsOneWidget);
      final blockId = harness.current(tester).trainingBlocks.single.id;
      final name = find.byKey(ValueKey('training_block_name_$blockId'));
      await tester.enterText(name, 'Strength phase');
      await _Driver.tapKey(
        tester,
        'training_block_focus_${blockId}_${TrainingBlockFocus.strengthBiased.name}',
      );
      final notes = find.byKey(ValueKey('training_block_notes_$blockId'));
      await tester.ensureVisible(notes);
      await tester.enterText(notes, 'Add load when all reps are complete');
      await tester.pumpAndSettle();
      await _Driver.next(tester);
      expect(find.text(ProgrammeBuilderStrings.scheduleTitle), findsOneWidget);
      expect(find.text(ProgrammeBuilderStrings.nextWorkouts), findsOneWidget);
      await _Driver.next(tester);
      expect(find.text(ProgrammeBuilderStrings.workoutsTitle), findsOneWidget);
      expect(find.text(ProgrammeBuilderStrings.nextReview), findsOneWidget);
      await _Driver.next(tester);
      expect(
        find.byKey(const ValueKey('programme_builder_publish')),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.programmeReviewPhaseName(1, 'Strength phase')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('programme_builder_publish')),
      );
      await tester.tap(find.byKey(const ValueKey('programme_builder_publish')));
      await tester.pumpAndSettle();
      final block = harness.save.lastDraft!.trainingBlocks.single;
      expect(block.name, 'Strength phase');
      expect(block.focus, TrainingBlockFocus.strengthBiased);
      expect(block.progressionNotes, 'Add load when all reps are complete');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'training blocks create consecutive weeks and block navigation requires a name',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(
        draft: _Fixtures.draft().copyWith(name: 'New programme'),
      );
      await _Driver.load(tester, harness);
      await _Driver.next(tester);
      final next = find.byKey(const ValueKey('programme_builder_next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      await tester.tap(
        find.byKey(const ValueKey('programme_add_training_block')),
      );
      await tester.pumpAndSettle();
      final first = harness.current(tester).trainingBlocks.single;
      expect(first.weekCount, 4);
      expect(first.name, isEmpty);
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      expect(
        find.textContaining(AppStrings.trainingBlockWeekRange(1, 4)),
        findsOneWidget,
      );
      final name = find.byKey(ValueKey('training_block_name_${first.id}'));
      expect(tester.widget<TextFormField>(name).initialValue, isEmpty);
      await tester.enterText(name, ' ');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      await _Driver.step(tester, 2);
      expect(find.text(AppStrings.trainingBlockNameRequired), findsOneWidget);
      await tester.enterText(name, 'Volume');
      await tester.pumpAndSettle();
      final add = find.byKey(const ValueKey('programme_add_training_block'));
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      final second = harness.current(tester).trainingBlocks.last;
      expect(
        find.textContaining(AppStrings.trainingBlockWeekRange(5, 8)),
        findsOneWidget,
      );
      await _Driver.tapKey(tester, 'training_block_row_${first.id}');
      await _Driver.tapKey(tester, 'training_block_increase_${first.id}');
      expect(
        find.textContaining(AppStrings.trainingBlockWeekRange(6, 9)),
        findsOneWidget,
      );
      await _Driver.tapKey(tester, 'training_block_row_${second.id}');
      await _Driver.tapKey(tester, 'training_block_remove_${second.id}');
      expect(harness.current(tester).trainingBlocks, hasLength(1));
      expect(harness.current(tester).weeks, hasLength(5));
      await _Driver.next(tester);
      expect(find.text(ProgrammeBuilderStrings.scheduleTitle), findsOneWidget);
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'step validation blocks empty weeks and unassigned days through buttons and progress',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final draft = _Fixtures.draft(assigned: true);
      final harness = _Harness(
        draft: draft.copyWith(
          weeks: [
            draft.weeks!.single,
            const ProgrammeBuilderWeekDraft(
              id: 'week-2',
              weekNumber: 2,
              slots: [],
            ),
          ],
        ),
      );
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      final next = find.byKey(const ValueKey('programme_builder_next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      expect(
        find.text(AppStrings.programmeWeekNeedsWorkoutDay(2)),
        findsOneWidget,
      );
      await _Driver.step(tester, 3);
      expect(
        find.byKey(const ValueKey('programme_schedule_1_monday')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('programme_builder_publish')),
        findsNothing,
      );
      await _Driver.setTrainingDay(tester, 1, 'tuesday', training: true);
      expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
      await _Driver.next(tester);
      expect(find.text(ProgrammeBuilderStrings.workoutsTitle), findsOneWidget);
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      expect(
        find.text(AppStrings.programmeDayNeedsWorkout(2, 'Tuesday')),
        findsOneWidget,
      );
      await _Driver.step(tester, 4);
      expect(
        find.byKey(const ValueKey('programme_builder_publish')),
        findsNothing,
      );
      final blank = find.byKey(const ValueKey('programme_unassigned_week-2_0'));
      await tester.ensureVisible(blank);
      await tester.tap(blank);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(TemplateReassignmentBottomSheet),
          matching: find.text('Push Day'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
      await _Driver.next(tester);
      expect(
        find.byKey(const ValueKey('programme_builder_publish')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'step validation rechecks removals and permits going back to repair the schedule',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      await _Driver.openWorkouts(tester);
      final provider = AppProviders.programmeBuilderControllerProvider((
        mode: ProgrammeBuilderMode.create,
        programmeId: null,
      ));
      await harness.container(tester).read(provider.notifier).removeWeek(0);
      await tester.pumpAndSettle();
      final next = find.byKey(const ValueKey('programme_builder_next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      expect(find.text(AppStrings.addAtLeastOneWeek), findsOneWidget);
      await _Driver.step(tester, 4);
      expect(find.text(AppStrings.trainingBlocksRequired), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('programme_add_training_block')),
      );
      await tester.pumpAndSettle();
      final blockId = harness.current(tester).trainingBlocks.single.id;
      await tester.enterText(
        find.byKey(ValueKey('training_block_name_$blockId')),
        'Base',
      );
      final decrease = find.byKey(ValueKey('training_block_decrease_$blockId'));
      for (var i = 0; i < 3; i++) {
        await tester.ensureVisible(decrease);
        await tester.tap(decrease);
        await tester.pumpAndSettle();
      }
      await _Driver.next(tester);
      expect(
        find.byKey(const ValueKey('programme_builder_publish')),
        findsNothing,
      );
      await _Driver.setTrainingDay(tester, 0, 'monday', training: true);
      await _Driver.next(tester);
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      await _Driver.step(tester, 2);
      await _Driver.setTrainingDay(tester, 0, 'monday', training: false);
      expect(
        find.text(AppStrings.programmeWeekNeedsWorkoutDay(1)),
        findsOneWidget,
      );
      expect(find.text(ProgrammeBuilderStrings.scheduleTitle), findsOneWidget);
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a schedule rest day removes its workout and the programme saves the rest',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.workouts());
      await _Driver.load(tester, harness);
      await _Driver.openWorkouts(tester);
      await _Driver.tapKey(tester, 'programme_template_pull');
      expect(
        find.byKey(const ValueKey('programme_workout_card_pull')),
        findsOneWidget,
      );
      await _Driver.step(tester, 2);
      await _Driver.setTrainingDay(tester, 0, 'wednesday', training: false);
      final slots = harness.current(tester).weeks!.single.slots!;
      expect(slots, hasLength(1));
      expect(slots.single.scheduledDay, TrainingDay.monday);
      await _Driver.next(tester);
      expect(
        find.byKey(const ValueKey('programme_template_push')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('programme_template_pull')),
        findsNothing,
      );
      expect(find.byType(TemplateReassignmentBottomSheet), findsNothing);
      await _Driver.next(tester);
      await _Driver.tapKey(tester, 'programme_builder_publish');
      expect(harness.save.calls, 1);
      expect(harness.save.lastDraft!.weeks!.single.slots, hasLength(1));
      expect(harness.workouts.saveCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('schedule day sheet removes days only in the selected week', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final draft = _Fixtures.draft(assigned: true);
    final first = draft.weeks!.single;
    final harness = _Harness(
      draft: draft.copyWith(
        weeks: [
          first,
          first.copyWith(
            id: 'week-2',
            weekNumber: 2,
            slots: [
              first.slots!.single,
              const ProgrammeBuilderWorkoutSlotDraft(
                slotIndex: 1,
                scheduledDayIndex: 1,
                scheduledDay: TrainingDay.tuesday,
              ),
            ],
          ),
        ],
      ),
    );
    await _Driver.load(tester, harness);
    await _Driver.openSchedule(tester);
    await _Driver.tapKey(tester, 'programme_week_cell_2');
    expect(
      find.byKey(const ValueKey('programme_schedule_1_tuesday')),
      findsOneWidget,
    );
    await _Driver.setTrainingDay(tester, 1, 'tuesday', training: false);
    expect(harness.current(tester).weeks!.last.slots, hasLength(1));
    expect(find.byType(TemplateReassignmentBottomSheet), findsNothing);
    await _Driver.setTrainingDay(tester, 1, 'monday', training: false);
    final weeks = harness.current(tester).weeks!;
    expect(weeks.first.slots, hasLength(1));
    expect(weeks.last.slots, isEmpty);
    expect(find.byType(WorkoutBuilderScreen), findsNothing);
    await _Driver.setTrainingDay(tester, 1, 'monday', training: true);
    expect(
      harness.current(tester).weeks!.last.slots!.single.scheduledDay,
      TrainingDay.monday,
    );
    expect(harness.current(tester).weeks!.last.slots!.single.template, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a training day without a workout appears unassigned in the same week of Define Workouts',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final draft = _Fixtures.draft(assigned: true);
      final first = draft.weeks!.single;
      final harness = _Harness(
        draft: draft.copyWith(
          weeks: [
            first,
            first.copyWith(
              id: 'week-2',
              weekNumber: 2,
              slots: [
                first.slots!.single,
                const ProgrammeBuilderWorkoutSlotDraft(
                  slotIndex: 1,
                  scheduledDayIndex: 1,
                  scheduledDay: TrainingDay.tuesday,
                ),
              ],
            ),
          ],
        ),
      );
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      await _Driver.tapKey(tester, 'programme_week_cell_2');
      await _Driver.setTrainingDay(tester, 1, 'wednesday', training: true);
      final weeks = harness.current(tester).weeks!;
      expect(weeks.first.slots, hasLength(1));
      expect(weeks.last.slots, hasLength(3));
      expect(weeks.last.slots![1].template, isNull);
      expect(weeks.last.slots!.last.template, isNull);
      expect(weeks.last.slots!.last.scheduledDay, TrainingDay.wednesday);
      await _Driver.next(tester);
      final tab = find.byKey(const ValueKey('programme_unassigned_week-2_2'));
      expect(tab, findsOneWidget);
      expect(tester.getRect(tab).right, lessThanOrEqualTo(390));
      expect(
        find.byKey(const ValueKey('programme_unassigned_week-2_1')),
        findsOneWidget,
      );
      expect(find.byType(WorkoutBuilderScreen), findsNothing);
      expect(find.byType(TemplateReassignmentBottomSheet), findsNothing);
      expect(harness.workouts.saveCalls, 0);
      expect(harness.save.calls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Training Blocks has one independent day template per selected week',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final draft = _Fixtures.draft(assigned: true);
      final firstWeek = draft.weeks!.single;
      final monday = firstWeek.slots!.single;
      final repeated = firstWeek.copyWith(
        slots: [
          monday,
          monday.copyWith(
            slotIndex: 1,
            scheduledDayIndex: 2,
            scheduledDay: TrainingDay.wednesday,
          ),
          monday.copyWith(
            slotIndex: 2,
            scheduledDayIndex: 4,
            scheduledDay: TrainingDay.friday,
          ),
        ],
      );
      final harness = _Harness(
        draft: draft.copyWith(
          weeks: [
            repeated,
            repeated.copyWith(id: 'week-2', weekNumber: 2),
          ],
        ),
      );
      await _Driver.load(tester, harness);
      await _Driver.openWorkouts(tester);
      var weeks = harness.current(tester).weeks!;
      expect(
        weeks.first.slots!.map((slot) => slot.template!.id).toSet(),
        hasLength(3),
      );
      for (final slot in weeks.first.slots!) {
        expect(
          find.byKey(ValueKey('programme_template_${slot.template!.id}')),
          findsOneWidget,
        );
      }
      final wednesday = weeks.first.slots![1].template!;
      await _Driver.tapKey(tester, 'programme_template_${wednesday.id}');
      expect(
        find.byKey(ValueKey('programme_workout_card_${wednesday.id}')),
        findsOneWidget,
      );
      await _Driver.tapKey(
        tester,
        'programme_exercise_${wednesday.exercises.single.id}',
      );
      final weight = find.descendant(
        of: find.byKey(
          ValueKey(
            'builder_weight_${wednesday.exercises.single.sets.single.id}',
          ),
        ),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(weight);
      await tester.enterText(weight, '42.5');
      await tester.pumpAndSettle();
      await _Driver.tapKey(tester, 'builder_add_set');
      await _Driver.tapKey(tester, 'programme_exercise_done');
      weeks = harness.current(tester).weeks!;
      expect(
        weeks.first.slots![1].template!.exercises.single.sets,
        hasLength(2),
      );
      expect(
        weeks
            .first
            .slots![1]
            .template!
            .exercises
            .single
            .sets
            .first
            .prescribedWeightKg,
        42.5,
      );
      for (final index in [0, 2]) {
        expect(
          weeks.first.slots![index].template!.exercises.single.sets,
          hasLength(1),
        );
        expect(
          weeks
              .first
              .slots![index]
              .template!
              .exercises
              .single
              .sets
              .single
              .prescribedWeightKg,
          30,
        );
      }
      await _Driver.tapKey(tester, 'programme_workouts_week_pill_1');
      expect(
        find.byKey(ValueKey('programme_template_${wednesday.id}')),
        findsNothing,
      );
      for (final slot in harness.current(tester).weeks!.last.slots!) {
        expect(
          find.byKey(ValueKey('programme_template_${slot.template!.id}')),
          findsOneWidget,
        );
      }
      for (final slot in harness.current(tester).weeks!.last.slots!) {
        expect(slot.template!.exercises.single.sets, hasLength(1));
        expect(
          slot.template!.exercises.single.sets.single.prescribedWeightKg,
          30,
        );
      }
      await _Driver.next(tester);
      await tester.ensureVisible(
        find.byKey(const Key('programme_builder_publish')),
      );
      await tester.tap(find.byKey(const Key('programme_builder_publish')));
      await tester.pumpAndSettle();
      expect(harness.save.calls, 1);
      final saved = harness.save.lastDraft!.weeks!;
      expect(
        saved
            .expand((week) => week.slots!)
            .map((slot) => slot.template!.id)
            .toSet(),
        hasLength(6),
      );
      expect(
        saved
            .first
            .slots![1]
            .template!
            .exercises
            .single
            .sets
            .first
            .prescribedWeightKg,
        42.5,
      );
      expect(
        saved
            .last
            .slots![1]
            .template!
            .exercises
            .single
            .sets
            .single
            .prescribedWeightKg,
        30,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'an unassigned workout day gets its own template and becomes editable immediately',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final draft = _Fixtures.draft(assigned: true);
      final week = draft.weeks!.single;
      final monday = week.slots!.single;
      final harness = _Harness(
        draft: draft.copyWith(
          weeks: [
            week.copyWith(
              slots: [
                monday,
                monday.copyWith(
                  slotIndex: 1,
                  scheduledDayIndex: 2,
                  scheduledDay: TrainingDay.wednesday,
                  clearTemplate: true,
                ),
              ],
            ),
          ],
        ),
      );
      await _Driver.load(tester, harness);
      await _Driver.openWorkouts(tester);
      final unassigned = find.byKey(
        ValueKey('programme_unassigned_${week.id}_1'),
      );
      expect(unassigned, findsOneWidget);
      expect(
        find.byKey(const ValueKey('programme_template_push')),
        findsOneWidget,
      );
      await tester.ensureVisible(unassigned);
      await tester.tap(unassigned);
      await tester.pumpAndSettle();
      final choice = find.descendant(
        of: find.byType(TemplateReassignmentBottomSheet),
        matching: find.text('Push Day'),
      );
      expect(choice, findsOneWidget);
      await tester.tap(choice);
      await tester.pumpAndSettle();
      final slots = harness.current(tester).weeks!.single.slots!;
      expect(slots[1].template!.id, isNot(slots[0].template!.id));
      expect(
        find.byKey(ValueKey('programme_workout_card_${slots[1].template!.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          ValueKey(
            'programme_exercise_${slots[1].template!.exercises.single.id}',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Create template opens the workout builder and saves only with its programme',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      await _Driver.createTemplateFromMonday(tester);
      expect(
        find.text(AppStrings.programmeTemplateBuilderHint),
        findsOneWidget,
      );
      expect(
        tester
            .widget<WorkoutBuilderScreen>(find.byType(WorkoutBuilderScreen))
            .mode,
        WorkoutBuilderMode.programmeTemplate,
      );
      await _Driver.authorProgrammeWorkout(tester, 'Programme Pull');
      await _Driver.saveTemplate(tester);
      expect(find.byType(WorkoutBuilderScreen), findsNothing);
      expect(find.byType(ProgrammeBuilderScreen), findsOneWidget);
      var template = harness
          .current(tester)
          .weeks!
          .single
          .slots!
          .single
          .template!;
      expect(template.name, 'Programme Pull');
      expect(template.exercises.single.exerciseRef, 'Cable Row');
      expect(template.exercises.single.notes, 'Smooth repetitions');
      expect(template.exercises.single.sets.single.prescribedRepsExact, 12);
      expect(template.exercises.single.sets.single.prescribedWeightKg, 25);
      expect(template.exercises.single.sets.single.restSeconds, 90);
      expect(harness.workouts.saveCalls, 0);
      expect(harness.save.calls, 0);
      await _Driver.openDay(tester, 0, 'monday');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('programme_day_slot_0')),
          matching: find.text('Programme Pull'),
        ),
        findsOneWidget,
      );
      await _Driver.tapKey(tester, 'programme_day_slot_0');
      final sheet = find.byType(TemplateReassignmentBottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text('Programme Pull')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text(AppStrings.programmeTemplates),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text(AppStrings.noSavedWorkoutsToImport),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip(AppStrings.close));
      await tester.pumpAndSettle();
      await _Driver.next(tester);
      await _Driver.next(tester);
      await tester.ensureVisible(
        find.byKey(const Key('programme_builder_publish')),
      );
      await tester.tap(find.byKey(const Key('programme_builder_publish')));
      await tester.pumpAndSettle();
      expect(harness.save.calls, 1);
      template = harness.save.lastDraft!.weeks!.single.slots!.single.template!;
      expect(template.name, 'Programme Pull');
      expect(template.exercises.single.sets.single.prescribedWeightKg, 25);
      expect(harness.workouts.saveCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cancelling a programme workout keeps its assignment and discards only the child draft',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      await _Driver.createTemplateFromMonday(tester);
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.workoutNameHint),
        'Discard this template',
      );
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.unsavedChangesMessage), findsOneWidget);
      await tester.tap(find.text(DialogStrings.keepEditing));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutBuilderScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.discardChanges));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutBuilderScreen), findsNothing);
      expect(
        harness.current(tester).weeks!.single.slots!.single.template!.name,
        'Push Day',
      );
      expect(harness.workouts.saveCalls, 0);
      await _Driver.createTemplateFromMonday(tester);
      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, AppStrings.workoutNameHint),
            )
            .controller!
            .text,
        isEmpty,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('workout_builder_save')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a new schedule training day stays unassigned until a workout is created for it',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.workouts());
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      await _Driver.setTrainingDay(tester, 0, 'tuesday', training: true);
      expect(find.byType(WorkoutBuilderScreen), findsNothing);
      expect(find.byType(TemplateReassignmentBottomSheet), findsNothing);
      final added = harness.current(tester).weeks!.single.slots!;
      expect(added, hasLength(3));
      expect(added.last.scheduledDay, TrainingDay.tuesday);
      expect(added.last.template, isNull);
      await _Driver.next(tester);
      final unassigned = find.byKey(
        ValueKey(
          'programme_unassigned_${harness.current(tester).weeks!.single.id}_2',
        ),
      );
      await _Driver.tapFinder(tester, unassigned);
      expect(find.byType(TemplateReassignmentBottomSheet), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(TemplateReassignmentBottomSheet),
          matching: find.text(AppStrings.createTemplate),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutBuilderScreen), findsOneWidget);
      await _Driver.authorProgrammeWorkout(tester, 'Programme Legs');
      await _Driver.saveTemplate(tester);
      final slots = harness.current(tester).weeks!.single.slots!;
      expect(slots, hasLength(3));
      expect(slots.map((slot) => slot.template!.name), [
        'Push Day',
        'Pull Day',
        'Programme Legs',
      ]);
      expect(slots.last.scheduledDay, TrainingDay.tuesday);
      expect(harness.workouts.saveCalls, 0);
      expect(harness.save.calls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'details matches the supplied hierarchy and edits the local draft',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 884));
      final harness = _Harness();
      await _Driver.load(tester, harness);
      expect(find.text(ProgrammeBuilderStrings.newProgram), findsOneWidget);
      expect(find.text(ProgrammeBuilderStrings.saveDraft), findsOneWidget);
      expect(find.bySemanticsLabel(AppStrings.close), findsNothing);
      expect(find.text(ProgrammeBuilderStrings.detailsTitle), findsOneWidget);
      expect(find.text(ProgrammeBuilderStrings.primaryGoal), findsOneWidget);
      expect(find.text(ProgrammeBuilderStrings.nextBlocks), findsOneWidget);
      expect(
        find.byKey(const ValueKey('programme_builder_navigation')),
        findsNothing,
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('programme_name_field')),
          matching: find.byType(TextField),
        ),
        'Summer Strength',
      );
      await tester.tap(find.text(AppStrings.hypertrophyGoal));
      await tester.pumpAndSettle();
      expect(harness.current(tester).name, 'Summer Strength');
      expect(
        harness.current(tester).goalTags,
        containsAll([GoalTag.buildMuscle, GoalTag.increaseStrength]),
      );
      expect(
        tester
            .getRect(find.byKey(const ValueKey('programme_builder_next_bar')))
            .bottom,
        884,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Details requires a trimmed name and a goal before enabling Next',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft().copyWith(goalTags: {}));
      await _Driver.load(tester, harness);
      final next = find.byKey(const ValueKey('programme_builder_next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      await tester.enterText(find.byType(TextField).first, '   ');
      await tester.tap(find.text(AppStrings.strengthGoal));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      await tester.enterText(find.byType(TextField).first, 'Summer Strength');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
      await tester.tap(find.text(AppStrings.strengthGoal));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      await tester.tap(find.text(AppStrings.hypertrophyGoal));
      await tester.pumpAndSettle();
      await _Driver.next(tester);
      expect(
        find.byKey(const ValueKey('programme_add_training_block')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'schedule training toggles and clears a template without losing the day',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      expect(find.text(ProgrammeBuilderStrings.scheduleTitle), findsOneWidget);
      await _Driver.openDay(tester, 0, 'monday');
      await _Driver.tapKey(tester, 'programme_day_clear_0');
      expect(
        harness.current(tester).weeks!.single.slots!.single.template,
        isNull,
      );
      await _Driver.setTrainingDay(tester, 0, 'tuesday', training: true);
      expect(harness.current(tester).weeks!.single.slots, hasLength(2));
      expect(
        harness.current(tester).weeks!.single.slots!.last.scheduledDay,
        TrainingDay.tuesday,
      );
      await _Driver.next(tester);
      expect(find.text(ProgrammeBuilderStrings.workoutsTitle), findsOneWidget);
      expect(_Driver.nextButton(tester).onPressed, isNull);
      expect(find.byKey(const Key('programme_builder_publish')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Save Draft requires a name without changing the current programme status',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 884));
      final harness = _Harness();
      await _Driver.load(tester, harness);
      await _Driver.tapKey(tester, 'programme_save_draft');
      expect(find.text(AppStrings.programmeInvalid), findsOneWidget);
      expect(find.text(AppStrings.programmeNameRequired), findsOneWidget);
      expect(harness.current(tester).status, ProgramStatus.inactive);
      expect(harness.save.calls, 0);
      expect(find.byType(ProgrammeBuilderScreen), findsOneWidget);
    },
  );

  testWidgets(
    'block shortening confirms removal and cancellation preserves workouts',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      harness
          .container(tester)
          .read(
            AppProviders.programmeBuilderControllerProvider(
              _Harness.argument,
            ).notifier,
          )
          .resizeWeeks(4);
      await tester.pumpAndSettle();
      await _Driver.next(tester);
      final blockId = harness.current(tester).trainingBlocks.single.id;
      final decrease = find.byKey(ValueKey('training_block_decrease_$blockId'));
      await tester.ensureVisible(decrease);
      await tester.tap(decrease);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.shortenProgrammeMessage), findsOneWidget);
      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(harness.current(tester).weeks, hasLength(4));
      await tester.tap(decrease);
      await tester.pumpAndSettle();
      await tester.tap(find.text(DialogStrings.shortenProgram));
      await tester.pumpAndSettle();
      expect(harness.current(tester).weeks, hasLength(3));
      expect(harness.current(tester).trainingBlocks.single.weekCount, 3);
      expect(
        harness.current(tester).weeks!.first.slots!.single.template!.id,
        'push',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('assigns an existing template to a newly enabled day', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness(draft: _Fixtures.draft(assigned: true));
    await _Driver.load(tester, harness);
    await _Driver.openSchedule(tester);
    await _Driver.openDay(tester, 0, 'wednesday');
    await _Driver.tapKey(tester, 'programme_day_choose');
    expect(find.byType(TemplateReassignmentBottomSheet), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(TemplateReassignmentBottomSheet),
        matching: find.text('Push Day'),
      ),
    );
    await tester.pumpAndSettle();
    final slots = harness.current(tester).weeks!.single.slots!;
    expect(slots, hasLength(2));
    expect(slots.last.scheduledDay, TrainingDay.wednesday);
    expect(slots.last.template!.id, isNot(slots.first.template!.id));
    expect(slots.last.template!.name, 'Push Day');
    expect(
      slots.last.template!.exercises.single.exerciseId,
      slots.first.template!.exercises.single.exerciseId,
    );
    expect(slots.first.template!.id, 'push');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Save Draft persists a valid programme as a local draft and exits',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      await tester.enterText(find.byType(TextField).first, 'Summer Strength');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('programme_save_draft')));
      await tester.pumpAndSettle();
      expect(harness.save.calls, 1);
      expect(harness.save.lastDraft!.status, ProgramStatus.draft);
      expect(harness.save.lastDraft!.active, isFalse);
      expect(
        harness.save.lastDraft!.weeks!.single.slots!.single.template!.id,
        'push',
      );
      expect(find.byType(ProgrammeBuilderScreen), findsNothing);
      expect(find.text('Library'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Save Draft preserves named details without requiring goals or weeks',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft().copyWith(goalTags: {}));
      await _Driver.load(tester, harness);
      await tester.enterText(find.byType(TextField).first, 'Work in progress');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('programme_save_draft')));
      await tester.pumpAndSettle();
      expect(harness.save.calls, 1);
      expect(harness.save.lastDraft!.status, ProgramStatus.draft);
      expect(harness.save.lastDraft!.active, isFalse);
      expect(harness.save.lastDraft!.weeks, isEmpty);
      expect(harness.save.lastDraft!.goalTags, isEmpty);
      expect(find.text('Library'), findsOneWidget);
    },
  );

  testWidgets('retrying Save Draft keeps draft intent and unfinished details', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness(draft: _Fixtures.draft().copyWith(goalTags: {}));
    harness.save.shouldThrow = true;
    await _Driver.load(tester, harness);
    await tester.enterText(find.byType(TextField).first, 'Work in progress');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('programme_save_draft')));
    await tester.pumpAndSettle();
    expect(harness.save.calls, 1);
    expect(find.byType(ProgrammeBuilderScreen), findsOneWidget);
    expect(harness.current(tester).name, 'Work in progress');
    harness.save.shouldThrow = false;
    final retry = find.text(AppStrings.retry);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(harness.save.calls, 2);
    expect(harness.save.lastDraft!.status, ProgramStatus.draft);
    expect(harness.save.lastDraft!.goalTags, isEmpty);
    expect(find.text('Library'), findsOneWidget);
  });

  testWidgets(
    'app bar Back returns through every stage and preserves the draft',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 884));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      final back = _Driver.back;
      final header = find.byKey(const ValueKey('programme_builder_header'));
      expect(find.descendant(of: header, matching: back), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Summer Strength');
      await tester.pumpAndSettle();
      for (var step = 1; step <= 4; step++) {
        await _Driver.next(tester);
        expect(find.descendant(of: header, matching: back), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('programme_builder_next_bar')),
            matching: back,
          ),
          findsNothing,
        );
      }
      for (var step = 3; step >= 0; step--) {
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(harness.current(tester).name, 'Summer Strength');
        expect(
          harness.current(tester).weeks!.single.slots!.single.template!.id,
          'push',
        );
        expect(back, findsOneWidget);
      }
      expect(find.text(ProgrammeBuilderStrings.primaryGoal), findsOneWidget);
      expect(harness.save.calls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Define Workouts switches templates and edits targets and notes in the exercise sheet',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.workouts());
      await _Driver.load(tester, harness);
      await _Driver.openWorkouts(tester);
      expect(find.text(ProgrammeBuilderStrings.workoutsTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey('programme_template_push')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('programme_template_pull')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('programme_workout_card_push')),
        findsOneWidget,
      );
      ProgrammeExerciseDraft exercise() => harness
          .current(tester)
          .weeks!
          .first
          .slots!
          .first
          .template!
          .exercises
          .first;

      Future<void> edit(String key, String text) async {
        final field = find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(field);
        await tester.enterText(field, text);
        await tester.pumpAndSettle();
      }

      await _Driver.tapKey(tester, 'programme_exercise_exercise');
      await edit('builder_reps_set', '8-12');
      await edit('builder_rpe_set', '7.5-8.5');
      await edit('builder_weight_set', '42.5');
      await tester.enterText(
        find.byKey(const ValueKey('programme_exercise_notes_exercise')),
        'Controlled lowering',
      );
      await tester.pumpAndSettle();
      await _Driver.tapKey(tester, 'builder_rest');
      await _Driver.tapKey(tester, 'builder_rest_option_90');
      var current = exercise();
      expect(current.sets.single.prescribedRepsExact, isNull);
      expect(current.sets.single.prescribedRepsMin, 8);
      expect(current.sets.single.prescribedRepsMax, 12);
      expect(current.sets.single.prescribedRpeMin, 7.5);
      expect(current.sets.single.prescribedRpeMax, 8.5);
      expect(current.sets.single.prescribedWeightKg, 42.5);
      expect(current.sets.single.restSeconds, 90);
      expect(current.notes, 'Controlled lowering');
      await _Driver.tapKey(tester, 'builder_add_set');
      current = exercise();
      expect(current.sets, hasLength(2));
      expect(current.sets.last.prescribedWeightKg, 42.5);
      expect(current.sets.last.setIndex, 1);
      await _Driver.tapKey(tester, 'builder_type_set');
      expect(exercise().sets.first.setType, SetType.warmup);
      final lastSet = exercise().sets.last.id;
      // Swipe from the set label so the drag does not start on a field.
      await tester.dragFrom(
        tester
                .getRect(find.byKey(ValueKey('builder_dismiss_$lastSet')))
                .centerLeft +
            const Offset(AppSpacing.md, 0),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(exercise().sets, hasLength(1));
      await _Driver.tapKey(tester, 'programme_exercise_done');
      for (final template in ['pull', 'push']) {
        await _Driver.tapKey(tester, 'programme_template_$template');
        expect(
          find.byKey(ValueKey('programme_workout_card_$template')),
          findsOneWidget,
        );
      }
      await _Driver.next(tester);
      await tester.tap(_Driver.back);
      await tester.pumpAndSettle();
      expect(exercise().notes, 'Controlled lowering');
      expect(exercise().sets.first.prescribedRepsMax, 12);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'every step keeps a sticky footer and Review publishes without activation controls',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      for (var step = 0; step < 5; step++) {
        final footer = find.byKey(const ValueKey('programme_builder_next_bar'));
        expect(footer, findsOneWidget);
        final bounds = tester.getRect(footer);
        expect(bounds.left, 0);
        expect(bounds.right, 390);
        expect(bounds.bottom, 1000);
        // Content ends where the footer starts.
        expect(
          tester
              .getRect(find.byKey(ValueKey('programme_builder_scroll_$step')))
              .bottom,
          bounds.top,
        );
        expect(
          find.text(
            step == 0
                ? ProgrammeBuilderStrings.cancel
                : ProgrammeBuilderStrings.back,
          ),
          findsOneWidget,
        );
        if (step < 4) {
          expect(harness.save.calls, 0);
          await _Driver.next(tester);
        }
      }
      expect(find.byType(AppTogglePill), findsNothing);
      expect(find.text(ProgrammeBuilderStrings.publish), findsOneWidget);
      expect(find.text(ProgrammeBuilderStrings.reviewTitle), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('programme_builder_publish')));
      await tester.pumpAndSettle();
      expect(harness.save.calls, 1);
      expect(harness.save.lastDraft!.active, isFalse);
      expect(harness.save.lastDraft!.status, ProgramStatus.inactive);
      expect(find.text('Library'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the footer sits above the phone safe area and content scrolls above it',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      final next = find.byKey(const ValueKey('programme_builder_next'));
      final initialBounds = tester.getRect(next);
      expect(initialBounds.bottom, lessThanOrEqualTo(1000 - 34));
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('programme_builder_scroll_0')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getRect(next), initialBounds);
      expect(
        tester
            .getBottomLeft(
              find.byKey(const ValueKey('programme_equipment_edit')),
            )
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('programme_builder_next_bar')),
              )
              .dy,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'week options duplicate, mark deload and remove weeks from the schedule grid',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.draft(assigned: true));
      await _Driver.load(tester, harness);
      await _Driver.openSchedule(tester);
      // Tapping the selected week opens its options.
      await _Driver.tapKey(tester, 'programme_week_cell_1');
      expect(find.text(ProgrammeBuilderStrings.weekOptions), findsOneWidget);
      expect(
        find.byKey(const ValueKey('programme_week_option_remove')),
        findsNothing,
      );
      await _Driver.tapKey(tester, 'programme_week_option_duplicate');
      expect(harness.current(tester).weeks, hasLength(2));
      expect(
        find.byKey(const ValueKey('programme_week_cell_2')),
        findsOneWidget,
      );
      await tester.longPress(
        find.byKey(const ValueKey('programme_week_cell_1')),
      );
      await tester.pumpAndSettle();
      await _Driver.tapKey(tester, 'programme_week_option_deload');
      expect(harness.current(tester).weeks!.first.weekType, WeekType.deload);
      expect(find.text(ProgrammeBuilderStrings.deloadLegend), findsOneWidget);
      await _Driver.tapKey(tester, 'programme_week_cell_2');
      await _Driver.tapKey(tester, 'programme_week_cell_2');
      await _Driver.tapKey(tester, 'programme_week_option_remove');
      expect(harness.current(tester).weeks, hasLength(1));
      expect(
        harness.current(tester).weeks!.first.slots!.first.template!.name,
        'Push Day',
      );
      // The Weeks stepper adds and removes weeks at the end.
      await _Driver.tapKey(tester, 'programme_weeks_plus');
      expect(harness.current(tester).weeks, hasLength(2));
      await _Driver.tapKey(tester, 'programme_weeks_minus');
      // The new week copies week 1's days, so dropping it asks first.
      expect(find.text(AppStrings.shortenProgrammeMessage), findsOneWidget);
      await tester.tap(find.text(DialogStrings.shortenProgram));
      await tester.pumpAndSettle();
      expect(harness.current(tester).weeks, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tapping an exercise row opens its sheet with the set grid', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness(draft: _Fixtures.workouts());
    await _Driver.load(tester, harness);
    await _Driver.openWorkouts(tester);
    await _Driver.tapKey(tester, 'programme_exercise_fly');
    expect(find.byType(BuilderSetGrid), findsOneWidget);
    expect(
      find.byKey(const ValueKey('programme_exercise_notes_fly')),
      findsOneWidget,
    );
    expect(find.byType(TemplateReassignmentBottomSheet), findsNothing);
    await _Driver.tapKey(tester, 'programme_exercise_done');
    expect(find.byType(BuilderSetGrid), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Define Workouts reorders and removes exercises in the draft', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness(draft: _Fixtures.workouts());
    await _Driver.load(tester, harness);
    await _Driver.openWorkouts(tester);
    await _Driver.tapKey(tester, 'programme_workout_reorder');
    await tester.tap(find.byTooltip(AppStrings.moveExerciseUp).last);
    await tester.pumpAndSettle();
    expect(
      harness
          .current(tester)
          .weeks!
          .first
          .slots!
          .first
          .template!
          .exercises
          .first
          .id,
      'fly',
    );
    await _Driver.tapKey(tester, 'programme_workout_reorder');
    await _Driver.tapKey(tester, 'programme_exercise_fly');
    await _Driver.tapKey(tester, 'programme_exercise_remove_fly');
    expect(
      harness
          .current(tester)
          .weeks!
          .first
          .slots!
          .first
          .template!
          .exercises
          .single
          .id,
      'exercise',
    );
    expect(
      find.byKey(const ValueKey('programme_exercise_exercise')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('programme_exercise_fly')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets(
      'Define Workouts fits 320px and 2x text in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        _Driver.viewport(tester, const Size(320, 844));
        final harness = _Harness(
          draft: _Fixtures.workouts(),
          dark: dark,
          scale: 2,
        );
        await _Driver.load(tester, harness);
        await _Driver.openWorkouts(tester);
        expect(
          find.text(ProgrammeBuilderStrings.workoutsTitle),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await _Driver.tapKey(tester, 'programme_exercise_exercise');
        expect(tester.takeException(), isNull);
        await _Driver.tapKey(tester, 'builder_add_set');
        expect(
          harness
              .current(tester)
              .weeks!
              .first
              .slots!
              .first
              .template!
              .exercises
              .first
              .sets,
          hasLength(2),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'mobile Define Workouts stacks the week, slot grid and workout card',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness(draft: _Fixtures.workouts());
      await _Driver.load(tester, harness);
      await _Driver.openWorkouts(tester);
      final slot = tester.getRect(
        find.byKey(const ValueKey('programme_template_push')),
      );
      final card = tester.getRect(
        find.byKey(const ValueKey('programme_workout_card_push')),
      );
      final row = tester.getRect(
        find.byKey(const ValueKey('programme_exercise_exercise')),
      );
      expect(slot.bottom, lessThan(card.top));
      expect(card.contains(row.center), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('edge back swipe returns through all steps and preserves edits', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness(draft: _Fixtures.draft(assigned: true));
    await _Driver.load(tester, harness);
    await tester.enterText(find.byType(TextField).first, 'Summer Strength');
    await tester.pumpAndSettle();
    for (var step = 0; step < 4; step++) {
      await _Driver.next(tester);
    }
    for (var step = 3; step >= 0; step--) {
      await tester.dragFrom(const Offset(4, 350), const Offset(180, 0));
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey('programme_builder_scroll_$step')),
        findsOneWidget,
      );
      expect(harness.current(tester).name, 'Summer Strength');
      expect(
        harness.current(tester).weeks!.single.slots!.single.template!.id,
        'push',
      );
      expect(find.text(AppStrings.unsavedProgrammeChanges), findsNothing);
    }
    await tester.dragFrom(const Offset(4, 350), const Offset(180, 0));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.unsavedProgrammeChanges), findsOneWidget);
    await tester.tap(_Driver.dialogText(DialogStrings.keepBuilding));
    await tester.pumpAndSettle();
    expect(harness.current(tester).name, 'Summer Strength');
    expect(harness.save.calls, 0);
  });

  testWidgets(
    'first-step back button guards edits and discard returns to library',
    (tester) async {
      _Driver.viewport(tester, const Size(390, 1000));
      final harness = _Harness();
      await _Driver.load(tester, harness);
      await tester.enterText(find.byType(TextField).first, 'Summer Strength');
      await tester.pumpAndSettle();
      final back = _Driver.back;
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.unsavedProgrammeChanges), findsOneWidget);
      await tester.tap(_Driver.dialogText(DialogStrings.keepBuilding));
      await tester.pumpAndSettle();
      expect(harness.current(tester).name, 'Summer Strength');
      await tester.tap(back);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.discardProgrammeChanges));
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeBuilderScreen), findsNothing);
      expect(find.text('Library'), findsOneWidget);
      expect(harness.save.calls, 0);
    },
  );

  for (final swipe in [false, true]) {
    testWidgets(
      'first-step clean back returns to previous screen: swipe=$swipe',
      (tester) async {
        _Driver.viewport(tester, const Size(390, 1000));
        final harness = _Harness();
        await _Driver.load(tester, harness);
        if (swipe) {
          await tester.dragFrom(const Offset(4, 350), const Offset(180, 0));
        } else {
          await tester.tap(_Driver.back);
        }
        await tester.pumpAndSettle();
        expect(find.byType(ProgrammeBuilderScreen), findsNothing);
        expect(find.text('Library'), findsOneWidget);
        expect(find.text(AppStrings.unsavedProgrammeChanges), findsNothing);
      },
    );
  }

  testWidgets('system back returns one step instead of leaving the builder', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness(draft: _Fixtures.draft(assigned: true));
    await _Driver.load(tester, harness);
    await _Driver.openWorkouts(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('programme_builder_scroll_2')),
      findsOneWidget,
    );
    expect(find.text(AppStrings.unsavedProgrammeChanges), findsNothing);
    expect(find.byType(ProgrammeBuilderScreen), findsOneWidget);
  });

  testWidgets('short, reversed and non-edge swipes do not navigate', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness(draft: _Fixtures.draft(assigned: true));
    await _Driver.load(tester, harness);
    await _Driver.next(tester);
    for (final drag in [
      (const Offset(4, 350), const Offset(35, 0)),
      (const Offset(4, 350), const Offset(-100, 0)),
      (const Offset(100, 350), const Offset(180, 0)),
      (const Offset(4, 350), const Offset(0, -180)),
    ]) {
      await tester.timedDragFrom(drag.$1, drag.$2, const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('programme_builder_scroll_1')),
        findsOneWidget,
      );
      expect(find.text(AppStrings.unsavedProgrammeChanges), findsNothing);
    }
  });

  for (final dark in [false, true]) {
    testWidgets('review floating publish fits 320px at 2x text: dark=$dark', (
      tester,
    ) async {
      _Driver.viewport(tester, const Size(320, 844));
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      final harness = _Harness(
        draft: _Fixtures.draft(assigned: true),
        dark: dark,
        scale: 2,
      );
      await _Driver.load(tester, harness);
      for (var step = 0; step < 4; step++) {
        await _Driver.next(tester);
      }
      final publish = find.byKey(const ValueKey('programme_builder_publish'));
      expect(tester.getSize(publish).height, greaterThanOrEqualTo(48));
      expect(tester.getBottomLeft(publish).dy, lessThanOrEqualTo(844 - 34));
      final workload = find.text(AppStrings.programmeReviewBusiestWeek(1));
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('programme_builder_scroll_4')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(workload).dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('programme_builder_next_bar')),
              )
              .dy,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(harness.save.calls, 1);
      expect(find.text('Library'), findsOneWidget);
    });
  }

  testWidgets('system back retains the dirty-draft discard confirmation', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 884));
    final harness = _Harness();
    await _Driver.load(tester, harness);
    await tester.enterText(find.byType(TextField).first, 'My programme');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.unsavedProgrammeChanges), findsOneWidget);
    await tester.tap(_Driver.dialogText(DialogStrings.keepBuilding));
    await tester.pumpAndSettle();
    expect(find.byType(ProgrammeBuilderScreen), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets(
      'small phone and large text fit details and schedule in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        _Driver.viewport(tester, const Size(320, 844));
        final harness = _Harness(dark: dark, scale: 2);
        await _Driver.load(tester, harness);
        expect(tester.takeException(), isNull);
        await tester.enterText(find.byType(TextField).first, 'Training Plan');
        await tester.pumpAndSettle();
        await _Driver.next(tester);
        expect(
          find.byKey(const ValueKey('programme_add_training_block')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Details keeps planning controls in their dedicated steps', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness();
    await _Driver.load(tester, harness);
    expect(find.text(ProgrammeBuilderStrings.primaryGoal), findsOneWidget);
    expect(
      find.byKey(const ValueKey('programme_duration_value')),
      findsOneWidget,
    );
    expect(find.text(AppStrings.addWeek), findsNothing);
    expect(find.text('Monday'), findsNothing);
    expect(
      find.byKey(const ValueKey('programme_add_training_block')),
      findsNothing,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('programme_builder_next')),
          )
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('Duration stepper sets the total weeks and fits the blocks', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness();
    await _Driver.load(tester, harness);
    expect(harness.current(tester).weeks ?? const [], isEmpty);
    await _Driver.tapKey(tester, 'programme_duration_plus');
    expect(harness.current(tester).weeks, hasLength(1));
    expect(harness.current(tester).trainingBlocks.single.weekCount, 1);
    await _Driver.tapKey(tester, 'programme_duration_plus');
    await _Driver.tapKey(tester, 'programme_duration_plus');
    expect(harness.current(tester).weeks, hasLength(3));
    expect(harness.current(tester).trainingBlocks.single.weekCount, 3);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('programme_duration_value')))
          .data,
      ProgrammeBuilderStrings.weeks(3),
    );
    await _Driver.tapKey(tester, 'programme_duration_minus');
    expect(harness.current(tester).weeks, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Equipment starts from the profile and Edit changes it', (
    tester,
  ) async {
    _Driver.viewport(tester, const Size(390, 1000));
    final harness = _Harness();
    await harness.profile.saveProfile(
      const ProfileEditDraft(equipmentAccess: {EquipmentTag.dumbbell}),
    );
    await _Driver.load(tester, harness);
    expect(harness.current(tester).equipment, {EquipmentTag.dumbbell});
    expect(
      find.text(ProgrammeLabels.equipment(EquipmentTag.dumbbell)),
      findsOneWidget,
    );
    await _Driver.tapKey(tester, 'programme_equipment_edit');
    await _Driver.tapKey(tester, 'programme_equipment_barbell');
    await _Driver.tapKey(tester, 'programme_equipment_dumbbell');
    await _Driver.tapKey(tester, 'programme_equipment_done');
    expect(harness.current(tester).equipment, {EquipmentTag.barbell});
    expect(
      find.text(ProgrammeLabels.equipment(EquipmentTag.barbell)),
      findsOneWidget,
    );
    expect((await harness.profile.getProfile())!.equipmentAccess, {
      EquipmentTag.dumbbell,
    });
    expect(tester.takeException(), isNull);
  });
}
