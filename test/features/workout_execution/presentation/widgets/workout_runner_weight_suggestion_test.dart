import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:aedify/shared/domain/unit_conversion.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/workout_execution/application/weight_suggestion_providers.dart';
import 'package:aedify/features/workout_execution/data/weight_suggestion_repository.dart';
import 'package:aedify/features/workout_execution/domain/weight_suggestion.dart';
import 'package:aedify/features/workout_execution/presentation/weight_suggestion_strings.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_weight_suggestion.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/workout_execution/weight_suggestion_fixtures.dart';

class _Evidence implements WeightSuggestionRepository {
  const _Evidence(this.evidence);
  final WeightSuggestionEvidence evidence;
  @override
  Stream<WeightSuggestionEvidence> watchEvidence(int exerciseId) =>
      Stream.value(evidence);
}

void main() {
  Widget app({
    required ValueChanged<WeightSuggestion> onUse,
    bool targets = true,
    double? entered,
    bool enabled = true,
    bool history = true,
    bool dark = false,
    double scale = 1,
    SetType type = SetType.working,
    PreferredUnit? unit,
  }) {
    final set = WeightSuggestionFixtures.set(
      targets: targets,
      weight: entered,
      type: type,
    );
    final member = WeightSuggestionFixtures.exercise(sets: [set]);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              child: WorkoutRunnerWeightSuggestion(
                session: WeightSuggestionFixtures.session(member: member),
                exercise: member,
                set: set,
                enabled: enabled,
                onUse: onUse,
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    return ProviderScope(
      overrides: [
        WeightSuggestionProviders.repositoryProvider.overrideWithValue(
          _Evidence(
            WeightSuggestionEvidence(
              supported: true,
              references: history ? [WeightSuggestionFixtures.reference()] : [],
            ),
          ),
        ),
        WeightSuggestionProviders.clockProvider.overrideWithValue(
          () => WeightSuggestionFixtures.now,
        ),
        if (unit != null)
          AnalyticsViewProviders.unitsProvider.overrideWithValue(
            AsyncData(unit),
          ),
      ],
      child: MaterialApp.router(
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        routerConfig: router,
      ),
    );
  }

  testWidgets(
    'planned target shows a proposal and only Use invokes the callback',
    (tester) async {
      WeightSuggestion? applied;
      await tester.pumpWidget(app(onUse: (value) => applied = value));
      await tester.pumpAndSettle();
      expect(find.text('Suggested 95 kg'), findsOneWidget);
      expect(applied, isNull);
      await tester.tap(find.byKey(const Key('runner_use_suggested_weight')));
      expect(applied!.weightKg, 95);
      expect(applied!.target.reps, 5);
      expect(applied!.target.rpe, 8);
    },
  );
  testWidgets('imperial suggestions round down to 5 lb and read in pounds', (
    tester,
  ) async {
    WeightSuggestion? applied;
    await tester.pumpWidget(
      app(onUse: (value) => applied = value, unit: PreferredUnit.imperial),
    );
    await tester.pumpAndSettle();
    // 95 kg in metric; the same estimate is 210 lb once rounded down to 5 lb.
    expect(
      find.text('Suggested 210 ${AppStrings.imperialWeightUnit}'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('runner_use_suggested_weight')));
    expect(
      UnitConversion.kilogramsToPounds(applied!.weightKg),
      closeTo(210, 1e-9),
    );
  });
  testWidgets('Use replaces an entered weight; paused logging cannot use', (
    tester,
  ) async {
    for (final config in [(42.0, true), (null, false)]) {
      var calls = 0;
      await tester.pumpWidget(
        app(onUse: (_) => calls++, entered: config.$1, enabled: config.$2),
      );
      await tester.pumpAndSettle();
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('runner_use_suggested_weight')),
      );
      expect(button.onPressed == null, !config.$2);
      button.onPressed?.call();
      expect(calls, config.$2 ? 1 : 0);
    }
  });
  testWidgets('the why sheet shows the real basis and Use applies it', (
    tester,
  ) async {
    WeightSuggestion? applied;
    await tester.pumpWidget(
      app(onUse: (value) => applied = value, entered: 42),
    );
    await tester.pumpAndSettle();
    final why = find.byKey(const Key('runner_weight_suggestion_reason'));
    await tester.ensureVisible(why);
    await tester.tap(why);
    await tester.pumpAndSettle();

    expect(find.text(WorkoutSheetStrings.estimate), findsOneWidget);
    expect(find.text(WorkoutSheetStrings.recentSets(1)), findsOneWidget);
    expect(find.textContaining('100 kg × 5 at RPE 9'), findsOneWidget);
    expect(find.text(WorkoutSheetStrings.plates('2.5 kg')), findsOneWidget);
    expect(find.text(WorkoutSheetStrings.keep('42 kg')), findsOneWidget);

    await tester.tap(find.byKey(const Key('weight_suggestion_use')));
    await tester.pumpAndSettle();
    expect(applied, isNotNull);
    expect(find.byKey(const Key('weight_suggestion_basis')), findsNothing);
  });
  testWidgets('with no weight entered the sheet says Not now and closes', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(app(onUse: (_) => calls++));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('runner_weight_suggestion_reason')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(WorkoutSheetStrings.notNow));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.byKey(const Key('weight_suggestion_basis')), findsNothing);
  });
  testWidgets(
    'standalone target picker validates inputs then offers a weight without applying it',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(app(targets: false, onUse: (_) => calls++));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('runner_choose_weight_target')));
      await tester.pumpAndSettle();
      final reps = find.descendant(
        of: find.byKey(const Key('weight_estimate_target_reps')),
        matching: find.byType(TextField),
      );
      await tester.enterText(reps, '0');
      await tester.tap(find.byKey(const Key('weight_estimate_calculate')));
      await tester.pumpAndSettle();
      expect(
        find.text(AppErrorStrings.weightSuggestionTargetInvalid),
        findsOneWidget,
      );
      await tester.enterText(reps, '5');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('weight_estimate_calculate')));
      await tester.pumpAndSettle();
      expect(find.text('Suggested 95 kg'), findsOneWidget);
      expect(calls, 0);
    },
  );
  testWidgets(
    'missing history leaves manual logging alone and warmups have no prompt',
    (tester) async {
      await tester.pumpWidget(app(history: false, onUse: (_) {}));
      await tester.pumpAndSettle();
      expect(find.text(WeightSuggestionStrings.noHistory), findsOneWidget);
      expect(
        find.byKey(const Key('runner_use_suggested_weight')),
        findsNothing,
      );
      await tester.pumpWidget(app(type: SetType.warmup, onUse: (_) {}));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('runner_weight_suggestion')), findsNothing);
    },
  );
  for (final dark in [false, true]) {
    testWidgets(
      'hint and provenance fit a small phone at 2x text: dark=$dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(app(dark: dark, scale: 2, onUse: (_) {}));
        await tester.pumpAndSettle();
        final why = find.byKey(const Key('runner_weight_suggestion_reason'));
        await tester.ensureVisible(why);
        await tester.tap(why);
        await tester.pumpAndSettle();
        expect(find.textContaining('100 kg × 5 at RPE 9'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
