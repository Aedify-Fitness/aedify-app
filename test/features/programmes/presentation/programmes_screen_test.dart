import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/app/feature_flags/feature_flags.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/programmes/application/list_programmes_use_case.dart';
import 'package:aedify/features/programmes/application/saved_workout_library_controller.dart';
import 'package:aedify/features/programmes/application/saved_workout_library_state.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/programmes_screen.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../plan_fixtures.dart';

class _ListProgrammes implements ListProgrammesUseCase {
  _ListProgrammes(this.items);

  final List<ProgrammeListItem> items;

  @override
  Future<List<ProgrammeListItem>> execute() async => items;
}

class _SavedWorkouts extends SavedWorkoutLibraryController {
  @override
  Future<SavedWorkoutLibraryState> build() async => SavedWorkoutLibraryState(
    isLoading: false,
    items: [
      SavedWorkoutListItem(
        id: 'saved-1',
        name: 'Upper body',
        status: SavedWorkoutStatus.active,
        exerciseCount: 4,
        updatedAt: DateTime(2026, 10, 24),
        modalities: const ['strength'],
        focus: 'Strength',
        estimatedDurationMinutes: 45,
      ),
    ],
  );

  @override
  Future<void> reload() async {}
}

abstract final class _Harness {
  static List<ProgrammeListItem> inactive() => [
    for (final status in [ProgramStatus.draft, ProgramStatus.inactive])
      ProgrammeListItem(
        id: status.name,
        name: status == ProgramStatus.draft
            ? 'Unfinished plan'
            : 'Published plan',
        status: status,
        active: false,
        weeksTotal: 2,
        daysPerWeek: 3,
        updatedAt: DateTime(2026),
      ),
  ];

  static Future<GoRouter> load(
    WidgetTester tester, {
    List<ProgrammeListItem>? items,
    bool aiEnabled = true,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const ProgrammesScreen()),
        GoRoute(
          path: AppRoutes.programmeBuilderEdit().path,
          name: AppRoutes.programmeBuilderEdit().name,
          builder: (_, state) =>
              Scaffold(body: Text('Editing ${state.pathParameters['id']}')),
        ),
        GoRoute(
          path: AppRoutes.generate().path,
          name: AppRoutes.generate().name,
          builder: (_, state) =>
              Scaffold(body: Text('Generate ${state.uri.query}')),
        ),
        GoRoute(
          path: AppRoutes.programmeCalendar().path,
          name: AppRoutes.programmeCalendar().name,
          builder: (_, state) =>
              Scaffold(body: Text('Calendar ${state.pathParameters['id']}')),
        ),
        GoRoute(
          path: AppRoutes.programmeWorkoutDetail().path,
          name: AppRoutes.programmeWorkoutDetail().name,
          builder: (_, state) => Scaffold(
            body: Text('Workout ${state.pathParameters['workoutId']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.featureFlagsProvider.overrideWithValue(
            FeatureFlags(aiEnabled: aiEnabled),
          ),
          AppProviders.listProgrammesUseCaseProvider.overrideWithValue(
            _ListProgrammes(items ?? inactive()),
          ),
          AppProviders.programmeSyncProvider.overrideWith(
            (ref, id) async => PlanFixtures.sync(),
          ),
          AppProviders.savedWorkoutLibraryControllerProvider.overrideWith(
            _SavedWorkouts.new,
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }
}

void main() {
  testWidgets('drafts open the builder while published plans open calendars', (
    tester,
  ) async {
    final router = await _Harness.load(tester);
    expect(find.text(PlanStrings.otherPrograms), findsNothing);
    expect(find.text(AppStrings.programmes), findsWidgets);
    expect(
      find.textContaining('${AppStrings.programmeDraft} · '),
      findsOneWidget,
    );
    await tester.tap(find.text('Unfinished plan'));
    await tester.pumpAndSettle();
    expect(find.text('Editing draft'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Published plan'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar inactive'), findsOneWidget);
  });

  testWidgets('draft options offer edit and delete but not activation', (
    tester,
  ) async {
    await _Harness.load(tester);
    await tester.tap(find.byKey(const ValueKey('plan_program_menu_draft')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.edit), findsOneWidget);
    expect(find.text(AppStrings.activateProgramme), findsNothing);
    expect(find.text(AppStrings.deleteProgramme), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('active programme shows progress, week strip and this week', (
    tester,
  ) async {
    await _Harness.load(
      tester,
      items: [PlanFixtures.active(), PlanFixtures.draft()],
    );

    expect(find.byKey(const ValueKey('plan_active_programme')), findsOneWidget);
    expect(find.text('Powerbuilding 8-week'), findsOneWidget);
    expect(
      tester
          .widget<Semantics>(find.byKey(const ValueKey('plan_completion_ring')))
          .properties
          .label,
      PlanStrings.completionSemantics(32),
    );
    expect(find.byKey(const ValueKey('plan_week_3')), findsOneWidget);
    expect(find.text(PlanStrings.week(3)), findsOneWidget);
    expect(find.text(AppStrings.today), findsOneWidget);
    expect(find.text(PlanStrings.done), findsNWidgets(2));

    // Five rows: leading and trailing rest days are trimmed.
    expect(find.byKey(const ValueKey('plan_day_4')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan_day_5')), findsNothing);
    await tester.scrollUntilVisible(
      find.text(PlanStrings.otherPrograms),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('plan_programs_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text(PlanStrings.otherPrograms), findsOneWidget);
  });

  testWidgets('a session row opens its workout; options can deactivate', (
    tester,
  ) async {
    await _Harness.load(tester, items: [PlanFixtures.active()]);

    await tester.tap(
      find.byKey(const ValueKey('plan_program_menu_programme-1')),
    );
    await tester.pumpAndSettle();
    expect(find.text(PlanStrings.deactivateProgram), findsOneWidget);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Upper A · Strength'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upper A · Strength'));
    await tester.pumpAndSettle();
    expect(
      find.text('Workout ${PlanFixtures.workoutId(3, 3)}'),
      findsOneWidget,
    );
  });

  testWidgets('completed programmes are labelled and can only be repeated', (
    tester,
  ) async {
    await _Harness.load(
      tester,
      items: [
        ProgrammeListItem(
          id: 'finished',
          name: 'Old plan',
          status: ProgramStatus.completed,
          active: false,
          weeksTotal: 2,
          daysPerWeek: 3,
          updatedAt: DateTime(2026),
        ),
        _Harness.inactive().last,
      ],
    );
    expect(find.textContaining('${AppStrings.completed} · '), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('plan_program_menu_finished')));
    await tester.pumpAndSettle();
    expect(find.text(PlanStrings.repeatProgram), findsOneWidget);
    expect(find.text(PlanStrings.duplicateProgram), findsOneWidget);
    expect(find.text(PlanStrings.markCompleted), findsNothing);
    expect(find.text(AppStrings.activateProgramme), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plan_program_menu_inactive')));
    await tester.pumpAndSettle();
    expect(find.text(PlanStrings.repeatProgram), findsNothing);
    await tester.tap(find.text(PlanStrings.markCompleted));
    await tester.pumpAndSettle();
    expect(find.text(PlanStrings.markCompletedTitle), findsOneWidget);
  });

  group('AI-generated programs', () {
    ProgrammeListItem finished(String id, String source) => ProgrammeListItem(
      id: id,
      name: 'Plan $id',
      status: ProgramStatus.completed,
      active: false,
      weeksTotal: 8,
      daysPerWeek: 3,
      updatedAt: DateTime(2026),
      source: source,
    );
    final items = [finished('ai', 'ai_generated'), finished('own', 'manual')];

    testWidgets('are labelled and can be filtered', (tester) async {
      await _Harness.load(tester, items: items);
      expect(find.textContaining('${AppStrings.aiGenerated} · '), findsOne);
      expect(find.textContaining('${AppStrings.custom} · '), findsOne);
      await tester.tap(find.byKey(const ValueKey('plan_filter_aiGenerated')));
      await tester.pumpAndSettle();
      expect(find.text('Plan ai'), findsOne);
      expect(find.text('Plan own'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('plan_filter_custom')));
      await tester.pumpAndSettle();
      expect(find.text('Plan ai'), findsNothing);
      expect(find.text('Plan own'), findsOne);
    });

    testWidgets('can be regenerated once finished; others start fresh', (
      tester,
    ) async {
      await _Harness.load(tester, items: items);
      await tester.tap(find.byKey(const ValueKey('plan_program_menu_own')));
      await tester.pumpAndSettle();
      expect(find.text(AiGenerationStrings.regenerateWithMaxes), findsNothing);
      expect(find.text(AiGenerationStrings.generateFresh), findsOne);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('plan_program_menu_ai')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AiGenerationStrings.regenerateWithMaxes));
      await tester.pumpAndSettle();
      expect(find.text('Generate scope=program&from=ai'), findsOne);
    });

    testWidgets('offer nothing while AI is switched off', (tester) async {
      await _Harness.load(tester, items: items, aiEnabled: false);
      expect(find.byKey(const ValueKey('plan_generate_action')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('plan_program_menu_ai')));
      await tester.pumpAndSettle();
      expect(find.text(AiGenerationStrings.regenerateWithMaxes), findsNothing);
      expect(find.text(AiGenerationStrings.generateFresh), findsNothing);
      expect(find.text(PlanStrings.repeatProgram), findsOne);
    });
  });

  testWidgets('an empty plan offers to generate a program', (tester) async {
    await _Harness.load(tester, items: const []);
    await tester.tap(find.text(AiGenerationStrings.generateProgramme));
    await tester.pumpAndSettle();
    expect(find.text('Generate scope=program'), findsOne);
  });

  testWidgets('Saved workouts tab shows the saved workout library', (
    tester,
  ) async {
    await _Harness.load(tester);

    await tester.tap(find.text(PlanStrings.savedWorkouts));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('plan_saved_workouts_pane')),
      findsOneWidget,
    );
    expect(find.text('Upper body'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('plan_create_action')))
          .tooltip,
      AppStrings.createWorkout,
    );
  });

  testWidgets('stacks without overflow at 320 px and 2x text', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _Harness.load(tester, items: [PlanFixtures.active()]);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text(PlanStrings.week(3)),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('plan_programs_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.takeException(), isNull);
  });
}
