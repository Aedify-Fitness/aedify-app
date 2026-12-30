import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_state.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_scenario.dart';
import 'package:aedify/features/ai_infrastructure/presentation/ai_fixtures_screen.dart';
import 'package:aedify/features/ai_infrastructure/presentation/ai_operation_panel.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> taps;

  Future<void> pump(
    WidgetTester tester,
    AiOperationState state, {
    bool dark = false,
    double textScale = 1,
  }) {
    taps = [];
    return tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(320, 568),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: AiOperationPanel(
                state: state,
                onConsent: () => taps.add('consent'),
                onConfirmCost: () => taps.add('cost'),
                onCancel: () => taps.add('cancel'),
                onRetry: () => taps.add('retry'),
                onRepairAgain: () => taps.add('repair'),
                onOpenSettings: () => taps.add('settings'),
                onReview: () => taps.add('review'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String id) async {
    final button = find.byKey(ValueKey('ai-$id'));
    await tester.ensureVisible(button);
    await tester.tap(button);
  }

  testWidgets('setup, consent, cost, failure and review offer one next step', (
    tester,
  ) async {
    await pump(
      tester,
      const AiOperationState(
        phase: AiOperationPhase.blockedProviderNotConfigured,
        error: AiErrorCode.apiKeyMissing,
      ),
    );
    expect(find.text(AppErrorStrings.aiKeyMissing), findsOneWidget);
    await tap(tester, 'settings');
    expect(taps, ['settings']);

    await pump(
      tester,
      const AiOperationState(
        phase: AiOperationPhase.awaitingConsent,
        missingConsents: {AiConsentType.byokTerms, AiConsentType.imageImport},
      ),
    );
    expect(find.text(AppStrings.aiConsentByokTerms), findsOneWidget);
    expect(find.text(AppStrings.aiConsentImageImport), findsOneWidget);
    await tap(tester, 'consent');
    await tap(tester, 'cancel');
    expect(taps, ['consent', 'cancel']);

    await pump(
      tester,
      const AiOperationState(
        phase: AiOperationPhase.awaitingCostConfirmation,
        estimatedCostUsd: 0.4,
      ),
    );
    expect(find.text(AppStrings.aiCostEstimate(r'$0.40')), findsOneWidget);
    await tap(tester, 'cost');
    expect(taps, ['cost']);

    await pump(
      tester,
      const AiOperationState(
        phase: AiOperationPhase.failedRetryable,
        error: AiErrorCode.schemaValidationFailed,
        outcome: AiInvalidOutcome(
          issues: [],
          retry: AiRepairTicket(
            invalidJson: 'PRIVATE',
            errorsJson: '[]',
            attempts: 1,
          ),
        ),
      ),
    );
    expect(find.textContaining('PRIVATE'), findsNothing);
    await tap(tester, 'retry');
    await tap(tester, 'repair');
    expect(taps, ['retry', 'repair']);

    await pump(
      tester,
      const AiOperationState(phase: AiOperationPhase.reviewReady),
    );
    await tap(tester, 'review');
    expect(taps, ['review']);
  });

  testWidgets('every phase lays out on a small phone with large text', (
    tester,
  ) async {
    for (final phase in AiOperationPhase.values) {
      for (final dark in [false, true]) {
        await pump(
          tester,
          AiOperationState(
            phase: phase,
            error: AiErrorCode.quotaExceeded,
            missingConsents: AiConsentType.values.toSet(),
          ),
          dark: dark,
          textScale: 2,
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$phase dark=$dark');
        if (phase.isWorking) {
          expect(find.text(AppStrings.cancel), findsOneWidget);
        }
      }
    }
  });

  testWidgets('developer fixtures run the real checks offline', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AiFixturesScreen(),
        ),
      ),
    );
    Future<void> run(AiFixtureScenario scenario) async {
      await tester.tap(find.byKey(ValueKey('fixture-${scenario.name}')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump();
    }

    await run(AiFixtureScenario.valid);
    expect(find.text(AppStrings.aiReviewReadyTitle), findsOneWidget);
    await run(AiFixtureScenario.unrepairable);
    expect(find.text(AppStrings.aiInvalidTitle), findsOneWidget);
    expect(find.text(AppStrings.aiRepairAgain), findsOneWidget);
    await run(AiFixtureScenario.offline);
    expect(find.text(AppErrorStrings.aiOffline), findsOneWidget);
    await run(AiFixtureScenario.needsInput);
    expect(find.text('Which muscles do you want to train?'), findsOneWidget);
  });
}
