import 'dart:async';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/programmes/application/programme_calendar_controller.dart';
import 'package:aedify/features/programmes/application/programme_calendar_state.dart';
import 'package:aedify/features/programmes/domain/programme_calendar_view_data.dart';
import 'package:aedify/features/programmes/presentation/programme_calendar_screen.dart';
import 'package:aedify/features/programmes/presentation/programme_calendar_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_calendar_grid.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/program_workout_status.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _CalendarController extends ProgrammeCalendarController {
  _CalendarController(this.nextState, {this.initial}) : super('fixture');

  ProgrammeCalendarState nextState;
  final Future<ProgrammeCalendarState>? initial;
  int reloadCount = 0;

  @override
  Future<ProgrammeCalendarState> build() async {
    if (initial != null) return await initial!;
    return nextState;
  }

  @override
  Future<void> reload() async {
    reloadCount++;
    state = const AsyncValue.loading();
    state = AsyncValue.data(await Future.value(nextState));
  }

  void fail() {
    state = AsyncValue.error(StateError('fixture failure'), StackTrace.current);
  }
}

class _CalendarFixtures {
  _CalendarFixtures._();

  static const programmeId = 'programme-1';
  static const scrollKey = ValueKey('programme_calendar_scroll');

  static ProgrammeCalendarState state({
    int weeks = 16,
    int? currentWeek = 12,
    List<int> omittedWeeks = const [],
    String name = 'Strength Programme',
    bool hasTodayWorkout = true,
    DateTime? startDate,
    ProgramStatus status = ProgramStatus.active,
    Set<int> completedWeeks = const {},
    Set<int> skippedWeeks = const {},
    Set<int> deloadWeeks = const {},
  }) {
    return ProgrammeCalendarState(
      viewData: ProgrammeCalendarViewData(
        name: name,
        description: 'Build a steady training habit.',
        weeksTotal: weeks,
        daysPerWeek: 1,
        isActive: status == ProgramStatus.active,
        status: status,
        startDate: startDate,
        todayWeekNumber: currentWeek,
        todayDayIndex: 0,
        todayWorkoutId: hasTodayWorkout && currentWeek != null
            ? 'workout-$currentWeek'
            : null,
        weeks: [
          for (var number = 1; number <= weeks; number++)
            if (!omittedWeeks.contains(number))
              WeekViewData(
                weekId: 'week-$number',
                weekNumber: number,
                weekType: deloadWeeks.contains(number)
                    ? WeekType.deload
                    : WeekType.normal,
                isCurrentWeek: number == currentWeek,
                isWeekCompleted: false,
                isWeekSkipped: false,
                days: [
                  DayViewData(
                    workoutId: 'workout-$number',
                    scheduledDayIndex: 0,
                    dayLabel: 'Monday',
                    title: 'Week $number strength',
                    exerciseCount: 3,
                    durationMinutes: 45,
                    status: completedWeeks.contains(number)
                        ? ProgramWorkoutStatus.completed
                        : skippedWeeks.contains(number)
                        ? ProgramWorkoutStatus.skipped
                        : ProgramWorkoutStatus.planned,
                    isToday: number == currentWeek,
                    isRestDay: false,
                    exercisePreview: const ['Squat', 'Row'],
                  ),
                  const DayViewData(
                    scheduledDayIndex: 1,
                    dayLabel: 'Tuesday',
                    title: AppStrings.activeRecovery,
                    exerciseCount: 0,
                    durationMinutes: 0,
                    status: ProgramWorkoutStatus.planned,
                    isToday: false,
                    isRestDay: true,
                    exercisePreview: [],
                  ),
                ],
              ),
        ],
      ),
    );
  }

  static Widget app({
    required Map<String, _CalendarController> controllers,
    Widget child = const ProgrammeCalendarScreen(programmeId: programmeId),
    GoRouter? router,
    WorkoutRunnerSessionViewData? activeSession,
    ThemeData? theme,
    double textScale = 1,
  }) {
    Widget builder(BuildContext context, Widget? child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    );
    return ProviderScope(
      overrides: [
        for (final entry in controllers.entries)
          AppProviders.programmeCalendarControllerProvider(
            entry.key,
          ).overrideWith(() => entry.value),
        AppProviders.activeWorkoutSessionProvider.overrideWith(
          (ref) async => activeSession,
        ),
      ],
      child: router == null
          ? MaterialApp(
              theme: theme ?? AppTheme.lightTheme,
              builder: builder,
              home: child,
            )
          : MaterialApp.router(
              theme: theme ?? AppTheme.lightTheme,
              builder: builder,
              routerConfig: router,
            ),
    );
  }

  static void mobile(WidgetTester tester, {double width = 390}) {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  static Finder verticalScrollable() => find
      .descendant(
        of: find.byKey(scrollKey),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      )
      .first;

  static Future<void> reveal(WidgetTester tester, Finder target) async {
    final scrollable = verticalScrollable();
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(target, 300, scrollable: scrollable);
    await tester.pumpAndSettle();
  }

  static Finder cell(int week, int day) =>
      find.byKey(ValueKey('programme_calendar_cell_${week}_$day'));

  static Color cellColour(WidgetTester tester, int week, int day) => tester
      .widget<Material>(
        find.descendant(of: cell(week, day), matching: find.byType(Material)),
      )
      .color!;

  static GoRouter router({ValueChanged<GoRouterState>? onDestination}) {
    final destinations = [
      AppRoutes.programmeBuilderEdit(),
      AppRoutes.programmeWorkoutDetail(),
      AppRoutes.workoutRunnerProgramWorkout(),
      AppRoutes.workoutRunnerActive(),
    ];
    return GoRouter(
      initialLocation: AppRoutes.programmeCalendar().path.replaceFirst(
        ':id',
        programmeId,
      ),
      routes: [
        GoRoute(
          path: AppRoutes.programmeCalendar().path,
          name: AppRoutes.programmeCalendar().name,
          builder: (context, state) =>
              ProgrammeCalendarScreen(programmeId: state.pathParameters['id']!),
        ),
        for (final destination in destinations)
          GoRoute(
            path: destination.path,
            name: destination.name,
            builder: (context, state) {
              onDestination?.call(state);
              return Scaffold(
                body: Center(
                  child: TextButton(
                    key: const ValueKey('return_to_calendar'),
                    onPressed: context.pop,
                    child: Text(destination.name),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

void main() {
  group('CalendarCellState', () {
    const week = WeekViewData(
      weekId: 'w',
      weekNumber: 1,
      weekType: WeekType.deload,
      isCurrentWeek: false,
      isWeekCompleted: false,
      isWeekSkipped: false,
      days: [],
    );
    DayViewData day({
      ProgramWorkoutStatus status = ProgramWorkoutStatus.planned,
      bool today = false,
      bool rest = false,
    }) => DayViewData(
      workoutId: rest ? null : 'x',
      scheduledDayIndex: 0,
      dayLabel: 'Monday',
      title: 'Upper',
      exerciseCount: 1,
      durationMinutes: 30,
      status: status,
      isToday: today,
      isRestDay: rest,
      exercisePreview: const [],
    );

    test('orders rest, done, today, missed, deload and planned', () {
      expect(
        CalendarCellState.of(week, day(rest: true)),
        CalendarCellState.rest,
      );
      expect(
        CalendarCellState.of(
          week,
          day(status: ProgramWorkoutStatus.completed, today: true),
        ),
        CalendarCellState.done,
      );
      expect(
        CalendarCellState.of(week, day(today: true)),
        CalendarCellState.today,
      );
      expect(
        CalendarCellState.of(week, day(status: ProgramWorkoutStatus.skipped)),
        CalendarCellState.missed,
      );
      expect(CalendarCellState.of(week, day()), CalendarCellState.deload);
      const normal = WeekViewData(
        weekId: 'n',
        weekNumber: 2,
        weekType: WeekType.normal,
        isCurrentWeek: false,
        isWeekCompleted: false,
        isWeekSkipped: false,
        days: [],
      );
      expect(CalendarCellState.of(normal, day()), CalendarCellState.planned);
    });
  });

  group('ProgrammeCalendarScreen', () {
    testWidgets('shows progress tiles, the week grid and today', (
      tester,
    ) async {
      _CalendarFixtures.mobile(tester);
      await tester.pumpWidget(
        _CalendarFixtures.app(
          controllers: {
            _CalendarFixtures.programmeId: _CalendarController(
              _CalendarFixtures.state(
                weeks: 4,
                currentWeek: 3,
                startDate: DateTime(2026, 1, 5),
                completedWeeks: {1},
                skippedWeeks: {2},
                deloadWeeks: {4},
              ),
            ),
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Strength Programme'), findsOneWidget);
      expect(
        find.text(ProgrammeCalendarStrings.completion(1, 4)),
        findsOneWidget,
      );
      expect(find.text(ProgrammeCalendarStrings.week(3)), findsOneWidget);
      // 4 weeks from Mon 5 Jan end on Sun 1 Feb.
      expect(find.text('1 Feb'), findsOneWidget);
      for (var week = 1; week <= 4; week++) {
        expect(
          find.byKey(ValueKey('programme_calendar_week_$week')),
          findsOneWidget,
        );
        expect(_CalendarFixtures.cell(week, 1), findsOneWidget);
      }
      final context = tester.element(_CalendarFixtures.cell(1, 0));
      Color fill(CalendarCellState state) =>
          CalendarCellColours.fill(context, state);
      expect(
        _CalendarFixtures.cellColour(tester, 1, 0),
        fill(CalendarCellState.done),
      );
      expect(
        _CalendarFixtures.cellColour(tester, 2, 0),
        fill(CalendarCellState.missed),
      );
      expect(
        _CalendarFixtures.cellColour(tester, 3, 0),
        fill(CalendarCellState.today),
      );
      expect(
        _CalendarFixtures.cellColour(tester, 4, 0),
        fill(CalendarCellState.deload),
      );
      for (final label in [
        ProgrammeCalendarStrings.done,
        ProgrammeCalendarStrings.today,
        ProgrammeCalendarStrings.planned,
        ProgrammeCalendarStrings.deload,
        ProgrammeCalendarStrings.missed,
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      final today = find.byKey(const ValueKey('programme_calendar_today'));
      await _CalendarFixtures.reveal(tester, today);
      expect(
        find.descendant(of: today, matching: find.text('Week 3 strength')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: today,
          matching: find.text(ProgrammeCalendarStrings.open),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('without a start date Ends shows a dash and rest days show', (
      tester,
    ) async {
      _CalendarFixtures.mobile(tester);
      await tester.pumpWidget(
        _CalendarFixtures.app(
          controllers: {
            _CalendarFixtures.programmeId: _CalendarController(
              _CalendarFixtures.state(
                weeks: 2,
                currentWeek: 1,
                hasTodayWorkout: false,
              ),
            ),
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('programme_calendar_kpi_ends')),
          matching: find.text(ProgrammeCalendarStrings.none),
        ),
        findsOneWidget,
      );
      final today = find.byKey(const ValueKey('programme_calendar_today'));
      await _CalendarFixtures.reveal(tester, today);
      expect(
        find.descendant(
          of: today,
          matching: find.text(ProgrammeCalendarStrings.restDay),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('programme_calendar_today_action')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('options offer edit, activation, archive and delete', (
      tester,
    ) async {
      _CalendarFixtures.mobile(tester);
      for (final status in [ProgramStatus.active, ProgramStatus.draft]) {
        await tester.pumpWidget(
          _CalendarFixtures.app(
            controllers: {
              _CalendarFixtures.programmeId: _CalendarController(
                _CalendarFixtures.state(
                  weeks: 1,
                  currentWeek: 1,
                  status: status,
                ),
              ),
            },
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey(
              'plan_program_menu_${_CalendarFixtures.programmeId}',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.edit), findsOneWidget);
        expect(
          find.text(PlanStrings.deactivateProgram),
          status == ProgramStatus.active ? findsOneWidget : findsNothing,
        );
        expect(find.text(AppStrings.archiveProgramme), findsOneWidget);
        expect(find.text(AppStrings.deleteProgramme), findsOneWidget);
        await tester.tapAt(const Offset(5, 800));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets(
      'shows loading, retries both error forms and explains empty data',
      (tester) async {
        _CalendarFixtures.mobile(tester);
        final initial = Completer<ProgrammeCalendarState>();
        final controller = _CalendarController(
          _CalendarFixtures.state(),
          initial: initial.future,
        );
        await tester.pumpWidget(
          _CalendarFixtures.app(
            controllers: {_CalendarFixtures.programmeId: controller},
          ),
        );
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        initial.complete(
          const ProgrammeCalendarState(
            errorMessage: AppStrings.programmeCalendarLoadFailed,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(AppStrings.programmeCalendarLoadFailed),
          findsOneWidget,
        );
        await tester.tap(find.text(AppStrings.retry));
        await tester.pumpAndSettle();
        expect(controller.reloadCount, 1);
        expect(find.byType(ProgrammeCalendarGrid), findsOneWidget);

        controller.fail();
        await tester.pumpAndSettle();
        expect(
          find.text(AppStrings.programmeCalendarLoadFailed),
          findsOneWidget,
        );
        controller.nextState = _CalendarFixtures.state(
          weeks: 0,
          currentWeek: null,
          hasTodayWorkout: false,
        );
        await tester.tap(find.text(AppStrings.retry));
        await tester.pumpAndSettle();
        expect(controller.reloadCount, 2);
        expect(find.text(AppStrings.noWeeksAdded), findsOneWidget);
        expect(
          find.text(AppStrings.programmeEmptyScheduleHint),
          findsOneWidget,
        );
        expect(find.byType(ProgrammeCalendarGrid), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    for (final destination in ['edit', 'cell', 'open', 'resume']) {
      testWidgets('$destination uses its named route and reloads on return', (
        tester,
      ) async {
        _CalendarFixtures.mobile(tester);
        final controller = _CalendarController(
          _CalendarFixtures.state(weeks: 1, currentWeek: 1),
        );
        String? visitedLocation;
        final router = _CalendarFixtures.router(
          onDestination: (state) => visitedLocation = state.uri.path,
        );
        addTearDown(router.dispose);
        final active = destination == 'resume'
            ? WorkoutRunnerSessionViewData(
                sessionId: 'session-1',
                name: 'Week 1 strength',
                source: SessionSource.program,
                status: WorkoutSessionStatus.inProgress,
                startedAt: DateTime(2026, 10, 23),
                programId: _CalendarFixtures.programmeId,
                programWorkoutId: 'workout-1',
                exercises: const [],
              )
            : null;
        await tester.pumpWidget(
          _CalendarFixtures.app(
            controllers: {_CalendarFixtures.programmeId: controller},
            router: router,
            activeSession: active,
          ),
        );
        await tester.pumpAndSettle();
        if (destination == 'edit') {
          await tester.tap(
            find.byKey(
              const ValueKey(
                'plan_program_menu_${_CalendarFixtures.programmeId}',
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(AppStrings.edit));
        } else {
          final Finder action = switch (destination) {
            'cell' => _CalendarFixtures.cell(1, 0),
            'open' => find.text(ProgrammeCalendarStrings.open),
            _ => find.text(ProgrammeCalendarStrings.resume),
          };
          await _CalendarFixtures.reveal(tester, action);
          await tester.tap(action);
        }
        await tester.pumpAndSettle();

        final expected = switch (destination) {
          'edit' => '/programmes/programme-1/edit',
          'resume' => '/workout/active',
          _ => '/programmes/programme-1/workouts/workout-1',
        };
        expect(visitedLocation, expected);
        await tester.tap(find.byKey(const ValueKey('return_to_calendar')));
        await tester.pumpAndSettle();
        expect(controller.reloadCount, 1);
        expect(find.byType(ProgrammeCalendarScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a week label opens Select day, and Edit opens that day', (
      tester,
    ) async {
      _CalendarFixtures.mobile(tester);
      final controller = _CalendarController(
        _CalendarFixtures.state(weeks: 2, currentWeek: 1),
      );
      GoRouterState? visited;
      final router = _CalendarFixtures.router(
        onDestination: (state) => visited = state,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _CalendarFixtures.app(
          controllers: {_CalendarFixtures.programmeId: controller},
          router: router,
        ),
      );
      await tester.pumpAndSettle();

      final label = find.byKey(
        const ValueKey('programme_calendar_week_2_label'),
      );
      await _CalendarFixtures.reveal(tester, label);
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.selectDay), findsOneWidget);
      expect(
        find.text(ProgrammeCalendarStrings.weekTitle(2, null)),
        findsOneWidget,
      );
      expect(find.text('Week 2 strength'), findsWidgets);

      // Rest days can't be chosen.
      await tester.tap(find.byKey(const ValueKey('select_day_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ProgrammeCalendarStrings.editDay('Monday')));
      await tester.pumpAndSettle();

      expect(visited?.uri.path, '/programmes/programme-1/edit');
      expect(visited?.extra, (weekNumber: 2, dayIndex: 0));
      await tester.tap(find.byKey(const ValueKey('return_to_calendar')));
      await tester.pumpAndSettle();
      expect(controller.reloadCount, 1);
    });

    testWidgets('rest cells are not buttons', (tester) async {
      _CalendarFixtures.mobile(tester);
      final router = _CalendarFixtures.router();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _CalendarFixtures.app(
          controllers: {
            _CalendarFixtures.programmeId: _CalendarController(
              _CalendarFixtures.state(weeks: 1, currentWeek: 1),
            ),
          },
          router: router,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(_CalendarFixtures.cell(1, 1));
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeCalendarScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('return_to_calendar')), findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets(
        'supports 320px and 2x text in ${dark ? 'dark' : 'light'} mode',
        (tester) async {
          _CalendarFixtures.mobile(tester, width: 320);
          await tester.pumpWidget(
            _CalendarFixtures.app(
              controllers: {
                _CalendarFixtures.programmeId: _CalendarController(
                  _CalendarFixtures.state(startDate: DateTime(2026, 1, 5)),
                ),
              },
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              textScale: 2,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await _CalendarFixtures.reveal(
            tester,
            find.byKey(const ValueKey('programme_calendar_today')),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
