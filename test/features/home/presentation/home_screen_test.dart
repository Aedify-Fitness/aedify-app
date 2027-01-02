import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/analytics/application/analytics_providers.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/features/home/home_strings.dart';
import 'package:aedify/features/home/application/home_providers.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/profile/domain/profile_view_data.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/home/presentation/home_screen.dart';
import 'package:aedify/features/lift_log/application/workout_history_controller.dart';
import 'package:aedify/features/lift_log/application/workout_history_state.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/features/profile/application/profile_controller.dart';
import 'package:aedify/features/programmes/application/programme_library_controller.dart';
import 'package:aedify/features/programmes/application/programme_library_state.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/theme/app_colors.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/widgets/app_bottom_navigation_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedProfileController extends ProfileController {
  _FixedProfileController(this.value);

  final ProfileState value;

  @override
  Future<ProfileState> build() async => value;
}

class _FixedProgrammeLibraryController extends ProgrammeLibraryController {
  _FixedProgrammeLibraryController(this.value);

  final ProgrammeLibraryState value;

  @override
  Future<ProgrammeLibraryState> build() async => value;
}

class _FixedWorkoutHistoryController extends WorkoutHistoryController {
  _FixedWorkoutHistoryController(this.value);

  final WorkoutHistoryState value;

  @override
  Future<WorkoutHistoryState> build() async => value;
}

class _HomeTestFixtures {
  _HomeTestFixtures._();

  static void useFixedMobileSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  static Widget app({
    required ProgrammeLibraryState programmeState,
    WorkoutHistoryState workoutHistory = const WorkoutHistoryState(
      items: [],
      isLoading: false,
    ),
    ProgrammeSync? sync,
    ThemeData? theme,
    ProfileState profile = const ProfileState(isLoading: false),
  }) {
    return ProviderScope(
      overrides: [
        AnalyticsViewProviders.unitsProvider.overrideWithValue(
          const AsyncData(PreferredUnit.metric),
        ),
        AnalyticsProviders.completedWorkingSetsProvider.overrideWith(
          (ref, query) => Stream.value([]),
        ),
        PlateauProviders.evaluationsProvider.overrideWith(
          (ref) => Stream.value([]),
        ),
        HomeProviders.hasBaselineCheckInProvider.overrideWith(
          (ref) async => false,
        ),
        AppProviders.profileControllerProvider.overrideWith(
          () => _FixedProfileController(profile),
        ),
        AppProviders.programmeLibraryControllerProvider.overrideWith(
          () => _FixedProgrammeLibraryController(programmeState),
        ),
        AppProviders.workoutHistoryControllerProvider.overrideWith(
          () => _FixedWorkoutHistoryController(workoutHistory),
        ),
        AppProviders.activeWorkoutSessionProvider.overrideWith(
          (ref) async => null,
        ),
        if (sync != null)
          AppProviders.programmeSyncProvider.overrideWith(
            (ref, id) async => sync,
          ),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: const HomeScreen(),
      ),
    );
  }

  static ProgrammeListItem activeProgramme() {
    return ProgrammeListItem(
      id: 'programme-1',
      name: 'Strength Base',
      status: ProgramStatus.active,
      active: true,
      weeksTotal: 4,
      daysPerWeek: 3,
      updatedAt: DateTime(2026, 7, 24),
    );
  }

  static ProgrammeSync scheduledWorkoutSync() {
    final timestamp = DateTime(2026, 7, 24);
    return ProgrammeSync(
      aggregate: ProgrammeAggregate(
        program: Program(
          id: 'programme-1',
          name: 'Strength Base',
          source: 'manual',
          creationMethod: 'manual',
          status: 'active',
          active: true,
          weeksTotal: 4,
          daysPerWeek: 3,
          goalTagsJson: '[]',
          equipmentJson: '[]',
          imported: false,
          sourceFileRetained: false,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
        templates: [
          ProgramWorkoutTemplate(
            id: 'template-1',
            programId: 'programme-1',
            templateKey: 'upper-a',
            name: 'Upper Body A',
            goalTagsJson: '[]',
            estimatedDurationMinutes: 45,
            sortOrder: 0,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        ],
        weeks: const [
          ProgramWeek(id: 'week-1', programId: 'programme-1', weekNumber: 1),
        ],
        workouts: [
          ProgramWorkout(
            id: 'workout-1',
            programId: 'programme-1',
            programWeekId: 'week-1',
            workoutTemplateId: 'template-1',
            occurrenceRef: 'week-1-day-1',
            name: 'Upper Body A',
            scheduledDayIndex: 0,
            status: 'planned',
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        ],
        exercises: const [],
        sets: const [],
        revisions: const [],
      ),
      resolution: const TodayWorkoutResolution(
        todayWorkoutId: 'workout-1',
        todayFlatIndex: 0,
        completedWorkoutIds: {},
      ),
    );
  }

  static ProgrammeSync restDaySync() {
    final scheduled = scheduledWorkoutSync();
    return ProgrammeSync(
      aggregate: scheduled.aggregate,
      resolution: const TodayWorkoutResolution(
        todayFlatIndex: 1,
        completedWorkoutIds: {},
      ),
    );
  }

  static ProgrammeSync emptyProgrammeSync() {
    final timestamp = DateTime(2026, 7, 24);
    return ProgrammeSync(
      aggregate: ProgrammeAggregate(
        program: Program(
          id: 'programme-1',
          name: 'Strength Base',
          source: 'manual',
          creationMethod: 'manual',
          status: 'active',
          active: true,
          weeksTotal: 4,
          daysPerWeek: 3,
          goalTagsJson: '[]',
          equipmentJson: '[]',
          imported: false,
          sourceFileRetained: false,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
        templates: const [],
        weeks: const [],
        workouts: const [],
        exercises: const [],
        sets: const [],
        revisions: const [],
      ),
      resolution: const TodayWorkoutResolution(completedWorkoutIds: {}),
    );
  }
}

void main() {
  group('HomeScreen', () {
    testWidgets('counts distinct consecutive workout days through yesterday', (
      tester,
    ) async {
      _HomeTestFixtures.useFixedMobileSurface(tester);
      final today = DateTime.now();
      final days = [1, 1, 2, 4];
      final items = [
        for (var index = 0; index < days.length; index++)
          WorkoutHistoryListItem(
            sessionId: 'session-$index',
            name: 'Workout',
            source: SessionSource.standalone,
            completedAt: DateTime(
              today.year,
              today.month,
              today.day - days[index],
              12,
            ),
            durationSeconds: null,
            exerciseCount: 1,
          ),
      ];
      await tester.pumpWidget(
        _HomeTestFixtures.app(
          programmeState: const ProgrammeLibraryState(
            items: [],
            isLoading: false,
          ),
          workoutHistory: WorkoutHistoryState(items: items, isLoading: false),
        ),
      );
      await tester.pumpAndSettle();

      final streakTile = find.byKey(const Key('home_streak_tile'));
      expect(
        find.descendant(of: streakTile, matching: find.text('2')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: streakTile,
          matching: find.text(HomeStrings.dayStreak),
        ),
        findsOneWidget,
      );
    });

    testWidgets('marks planned rest days on the 7-day bar with an outline', (
      tester,
    ) async {
      _HomeTestFixtures.useFixedMobileSurface(tester);
      final now = DateTime.now();
      DateTime daysAgo(int days) =>
          DateTime(now.year, now.month, now.day - days, 12);
      const trainedDaysAgo = [1, 2, 4];
      await tester.pumpWidget(
        _HomeTestFixtures.app(
          programmeState: const ProgrammeLibraryState(
            items: [],
            isLoading: false,
          ),
          workoutHistory: WorkoutHistoryState(
            isLoading: false,
            items: [
              for (final days in trainedDaysAgo)
                WorkoutHistoryListItem(
                  sessionId: 'session-$days',
                  name: 'Workout',
                  source: SessionSource.standalone,
                  completedAt: daysAgo(days),
                  durationSeconds: null,
                  exerciseCount: 1,
                ),
            ],
          ),
          // Training days are the weekdays trained; the rest are rest days.
          profile: ProfileState(
            isLoading: false,
            profile: ProfileViewData(
              displayName: null,
              experienceLevel: ExperienceLevel.values.first,
              goals: const {},
              equipmentAccess: const {},
              trainingDaysPerWeek: trainedDaysAgo.length,
              trainingDays: [
                for (final days in trainedDaysAgo)
                  TrainingDay.values[daysAgo(days).weekday - 1],
              ],
              targetSessionLengthMinutes: null,
              preferredUnits: PreferredUnit.metric,
              heightCm: null,
              bodyweightKg: null,
              favoriteExerciseIds: const [],
              substitutedExerciseIds: const [],
              injuriesLimitations: const [],
              otherNotes: null,
              sex: null,
              dateOfBirth: null,
              bench1RmKg: null,
              squat1RmKg: null,
              deadlift1RmKg: null,
              // Started five days ago: six days ago shows plain, not rest.
              createdAt: daysAgo(5),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final streakTile = find.byKey(const Key('home_streak_tile'));
      // Three days ago was rest, so the streak runs back to four days ago.
      expect(
        find.descendant(of: streakTile, matching: find.text('3')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: streakTile,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label == HomeStrings.streakSemantics(3, 3),
          ),
        ),
        findsOneWidget,
      );
      final outlined = tester
          .widgetList<Container>(
            find.descendant(of: streakTile, matching: find.byType(Container)),
          )
          .where((container) {
            final decoration = container.decoration;
            return decoration is BoxDecoration && decoration.border != null;
          });
      expect(outlined, hasLength(3));
    });

    testWidgets('guides first-run users to build a program or log a workout', (
      tester,
    ) async {
      _HomeTestFixtures.useFixedMobileSurface(tester);
      await tester.pumpWidget(
        _HomeTestFixtures.app(
          programmeState: const ProgrammeLibraryState(
            items: [],
            isLoading: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final panel = find.byKey(const Key('home_no_programme_panel'));
      expect(panel, findsOneWidget);
      expect(find.text(HomeStrings.welcome), findsOneWidget);
      expect(find.text(HomeStrings.firstSessionTitle), findsOneWidget);
      expect(
        find.descendant(
          of: panel,
          matching: find.text(HomeStrings.startHere.toUpperCase()),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: panel,
          matching: find.text(HomeStrings.pickHowToTrain),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('home_browse_programmes_button')),
          matching: find.text(HomeStrings.buildProgram),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('home_just_log_workout_button')),
          matching: find.text(HomeStrings.justLogWorkout),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home_first_week_checklist')),
        findsOneWidget,
      );
      expect(find.text(HomeStrings.logFirstWorkout), findsOneWidget);
      expect(find.text(HomeStrings.recordsHint), findsOneWidget);
      // First run has no data yet: no live tiles, plateau card, or profile.
      expect(find.byKey(const Key('home_volume_signal')), findsNothing);
      expect(find.byKey(const Key('home_plateau_signal')), findsNothing);
      expect(find.byKey(const Key('home_profile_button')), findsNothing);
      expect(find.byKey(const Key('home_start_workout_button')), findsNothing);
      expect(
        find.byKey(const Key('home_view_workout_details_button')),
        findsNothing,
      );
      expect(find.byType(FloatingActionButton), findsNothing);
      final homeList = tester.widget<ListView>(
        find.byKey(const Key('home_scroll_view')),
      );
      expect(
        (homeList.padding! as EdgeInsets).bottom,
        AppBottomNavigationScope.contentClearance(
          tester.element(find.byKey(const Key('home_scroll_view'))),
          fallback: AppSizing.navBarHeight + AppSpacing.xxl,
        ),
      );
    });

    testWidgets('keeps the plain no-programme state once history exists', (
      tester,
    ) async {
      _HomeTestFixtures.useFixedMobileSurface(tester);
      await tester.pumpWidget(
        _HomeTestFixtures.app(
          programmeState: const ProgrammeLibraryState(
            items: [],
            isLoading: false,
          ),
          workoutHistory: WorkoutHistoryState(
            items: [
              WorkoutHistoryListItem(
                sessionId: 'session-1',
                name: 'Workout',
                source: SessionSource.standalone,
                completedAt: DateTime(2026, 7, 1, 12),
                durationSeconds: null,
                exerciseCount: 1,
              ),
            ],
            isLoading: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final panel = find.byKey(const Key('home_no_programme_panel'));
      expect(
        find.descendant(
          of: panel,
          matching: find.text(AppStrings.scheduledToday.toUpperCase()),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: panel,
          matching: find.text(AppStrings.noActiveProgramme),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('home_browse_programmes_button')),
          matching: find.text(AppStrings.browseProgrammes),
        ),
        findsOneWidget,
      );
      expect(find.text(AppStrings.readyForSession), findsOneWidget);
      expect(find.byKey(const Key('home_profile_button')), findsOneWidget);
      expect(find.byKey(const Key('home_first_week_checklist')), findsNothing);
      expect(find.byKey(const Key('home_volume_signal')), findsOneWidget);
    });

    testWidgets('makes the scheduled workout Start CTA dominant', (
      tester,
    ) async {
      _HomeTestFixtures.useFixedMobileSurface(tester);
      final programme = _HomeTestFixtures.activeProgramme();
      await tester.pumpWidget(
        _HomeTestFixtures.app(
          programmeState: ProgrammeLibraryState(
            items: [programme],
            isLoading: false,
          ),
          sync: _HomeTestFixtures.scheduledWorkoutSync(),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('home_active_programme_panel')),
        120,
        scrollable: scrollable,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('home_workout_surface')),
        120,
        scrollable: scrollable,
      );

      expect(
        find.byKey(const Key('home_scheduled_workout_panel')),
        findsOneWidget,
      );
      expect(find.text('Upper Body A'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, AppStrings.startWorkout),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home_start_workout_button')),
        findsOneWidget,
      );
    });

    testWidgets(
      'orders the truthful home composition from signals to actions',
      (tester) async {
        _HomeTestFixtures.useFixedMobileSurface(tester);
        final programme = _HomeTestFixtures.activeProgramme();
        await tester.pumpWidget(
          _HomeTestFixtures.app(
            programmeState: ProgrammeLibraryState(
              items: [programme],
              isLoading: false,
            ),
            sync: _HomeTestFixtures.scheduledWorkoutSync(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getTopLeft(find.byKey(const Key('home_greeting_header'))).dy,
          AppSizing.homeContentTopOffset,
        );

        const orderedSectionKeys = [
          'home_greeting_header',
          'home_streak_tile',
          'home_workout_surface',
          'home_active_programme_panel',
          'home_plateau_signal',
          'home_quick_actions',
        ];
        for (var index = 0; index < orderedSectionKeys.length; index++) {
          final keyValue = orderedSectionKeys[index];
          final section = find.byKey(Key(keyValue));
          await tester.scrollUntilVisible(
            section,
            120,
            scrollable: find.byType(Scrollable).first,
          );
          if (keyValue == 'home_workout_surface') {
            expect(
              find.descendant(
                of: section,
                matching: find.text(HomeStrings.workoutMeta(0, 45)),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: section,
                matching: find.text(AppStrings.weekOf(1, 4)),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: section,
                matching: find.text(HomeStrings.details),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: section,
                matching: find.text(AppStrings.startWorkout),
              ),
              findsOneWidget,
            );
            final startButton = find.byKey(
              const Key('home_start_workout_button'),
            );
            final playIcon = find
                .descendant(of: startButton, matching: find.byType(SvgPicture))
                .first;
            expect(
              tester.getCenter(playIcon).dx,
              lessThan(
                tester
                    .getCenter(
                      find.descendant(
                        of: startButton,
                        matching: find.text(AppStrings.startWorkout),
                      ),
                    )
                    .dx,
              ),
            );
          }
          if (keyValue == 'home_active_programme_panel') {
            expect(
              find.descendant(
                of: section,
                matching: find.text(AppStrings.activeProgramLabel),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: section,
                matching: find.text('Strength Base'),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: section,
                matching: find.text(HomeStrings.sessionsLeft(1)),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: section,
                matching: find.text('${DateTime.now().day}'),
              ),
              findsOneWidget,
            );
          }
          if (keyValue == 'home_quick_actions') {
            expect(
              find.descendant(
                of: section,
                matching: find.text(AppStrings.generateWorkout),
              ),
              findsOneWidget,
            );
            final actionSize = tester.getSize(
              find.byKey(const Key('home_generate_workout_action')),
            );
            // Four columns across the 350 px content width with 8 px gaps.
            expect(actionSize.width, 81.5);
            expect(
              tester
                  .getSize(find.byKey(const Key('home_progress_photo_action')))
                  .height,
              actionSize.height,
            );
            expect(find.byType(FloatingActionButton), findsNothing);
            expect(
              find.descendant(
                of: section,
                matching: find.text(AppStrings.manualLog),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: section,
                matching: find.text(AppStrings.logBodyweight),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: section,
                matching: find.text(AppStrings.progressPhoto),
              ),
              findsOneWidget,
            );
          }
          if (index > 0) {
            final previousSection = find.byKey(
              Key(orderedSectionKeys[index - 1]),
            );
            expect(
              tester.getTopLeft(section).dy,
              greaterThan(tester.getTopLeft(previousSection).dy),
              reason:
                  '${orderedSectionKeys[index]} should follow '
                  '${orderedSectionKeys[index - 1]}',
            );
          }
        }
      },
    );

    testWidgets('does not show empty active programmes as complete', (
      tester,
    ) async {
      _HomeTestFixtures.useFixedMobileSurface(tester);
      final programme = _HomeTestFixtures.activeProgramme();
      await tester.pumpWidget(
        _HomeTestFixtures.app(
          programmeState: ProgrammeLibraryState(
            items: [programme],
            isLoading: false,
          ),
          sync: _HomeTestFixtures.emptyProgrammeSync(),
        ),
      );
      await tester.pumpAndSettle();

      final panel = find.byKey(const Key('home_active_programme_panel'));
      await tester.scrollUntilVisible(
        panel,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      // No resolved week: no week pill, no day strip, nothing marked done.
      expect(find.text(AppStrings.weekOf(4, 4)), findsNothing);
      expect(find.text(AppStrings.weekOf(1, 4)), findsNothing);
      expect(
        find.descendant(
          of: panel,
          matching: find.text(HomeStrings.sessionsLeft(0)),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows no workout today above the active programme', (
      tester,
    ) async {
      _HomeTestFixtures.useFixedMobileSurface(tester);
      final programme = _HomeTestFixtures.activeProgramme();
      await tester.pumpWidget(
        _HomeTestFixtures.app(
          programmeState: ProgrammeLibraryState(
            items: [programme],
            isLoading: false,
          ),
          sync: _HomeTestFixtures.restDaySync(),
        ),
      );
      await tester.pumpAndSettle();

      final activeProgrammePanel = find.byKey(
        const Key('home_active_programme_panel'),
      );
      final workoutSurface = find.byKey(const Key('home_workout_surface'));
      final noWorkoutPanel = find.byKey(const Key('home_no_workout_panel'));
      await tester.scrollUntilVisible(
        workoutSurface,
        120,
        scrollable: find.byType(Scrollable).first,
      );

      expect(noWorkoutPanel, findsOneWidget);
      expect(
        find.descendant(
          of: noWorkoutPanel,
          matching: find.text(AppStrings.rest.toUpperCase()),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: noWorkoutPanel,
          matching: find.text(AppStrings.noWorkoutToday),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: noWorkoutPanel,
          matching: find.text(AppStrings.noWorkoutTodayMessage),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: noWorkoutPanel,
          matching: find.text('Strength Base'),
        ),
        findsNothing,
      );
      expect(
        tester.getTopLeft(activeProgrammePanel).dy,
        greaterThan(tester.getTopLeft(workoutSurface).dy),
      );
      expect(
        find.descendant(
          of: noWorkoutPanel,
          matching: find.text(AppStrings.weekOf(1, 4)),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home_scheduled_workout_panel')),
        findsNothing,
      );
      expect(find.byKey(const Key('home_start_workout_button')), findsNothing);
      expect(
        find.byKey(const Key('home_view_workout_details_button')),
        findsNothing,
      );
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('uses flat v2 surfaces and the ink hero in dark mode', (
      tester,
    ) async {
      _HomeTestFixtures.useFixedMobileSurface(tester);
      await tester.pumpWidget(
        _HomeTestFixtures.app(
          programmeState: ProgrammeLibraryState(
            items: [_HomeTestFixtures.activeProgramme()],
            isLoading: false,
          ),
          sync: _HomeTestFixtures.scheduledWorkoutSync(),
          theme: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();

      Material materialOf(String key) => tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(Key(key)),
              matching: find.byType(Material),
            )
            .first,
      );
      final volumeCard = materialOf('home_volume_signal');
      expect(
        volumeCard.color,
        AppTheme.darkTheme.colorScheme.surfaceContainerLowest,
      );
      expect(volumeCard.elevation, 0);
      expect(
        materialOf('home_workout_surface').color,
        AppSemanticColors.dark.hero,
      );
    });
  });

  testWidgets('a finished programme offers its next steps', (tester) async {
    _HomeTestFixtures.useFixedMobileSurface(tester);
    final active = _HomeTestFixtures.activeProgramme();
    await tester.pumpWidget(
      _HomeTestFixtures.app(
        programmeState: ProgrammeLibraryState(
          items: [
            ProgrammeListItem(
              id: active.id,
              name: active.name,
              status: ProgramStatus.completed,
              active: true,
              weeksTotal: active.weeksTotal,
              daysPerWeek: active.daysPerWeek,
              updatedAt: active.updatedAt,
              source: 'ai_generated',
            ),
          ],
          isLoading: false,
        ),
        sync: _HomeTestFixtures.scheduledWorkoutSync(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(HomeStrings.finishedTitle('Strength Base')), findsOne);
    expect(find.byKey(const Key('home_regenerate_programme_button')), findsOne);
    expect(find.byKey(const Key('home_generate_programme_button')), findsOne);
    expect(find.byKey(const Key('home_repeat_programme_button')), findsOne);
    expect(find.byKey(const Key('home_choose_programme_button')), findsOne);
    expect(find.byKey(const Key('home_dismiss_completion_button')), findsOne);
    expect(tester.takeException(), isNull);
  });
}
