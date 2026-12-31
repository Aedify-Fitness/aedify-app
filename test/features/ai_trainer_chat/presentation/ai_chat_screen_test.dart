import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/router/feature_off_screen.dart';
import 'package:aedify/features/ai_trainer_chat/presentation/ai_chat_screen.dart';
import 'package:aedify/features/settings/domain/byok_config_view_data.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../app/m3/fake_m3_dependencies.dart';

class _AiTabHarness {
  _AiTabHarness._();

  static const keyPage = 'key page';

  static Future<void> pump(
    WidgetTester tester,
    FakeByokRepository repository, {
    Widget home = const AiChatScreen(),
  }) async {
    final router = GoRouter(
      initialLocation: '/under-test',
      routes: [
        GoRoute(path: '/under-test', builder: (_, _) => home),
        GoRoute(
          path: AppRoutes.byokSettings().path,
          name: AppRoutes.byokSettings().name,
          builder: (_, _) => const Scaffold(body: Text(keyPage)),
        ),
        GoRoute(
          path: AppRoutes.home().path,
          name: AppRoutes.home().name,
          builder: (_, _) => const Scaffold(body: Text(AppStrings.home)),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.byokRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump();
  }
}

void main() {
  group('AiChatScreen', () {
    testWidgets('without a key it invites the user to add one', (tester) async {
      await _AiTabHarness.pump(tester, FakeByokRepository());

      expect(find.text(AppStrings.aiComingSoon), findsOneWidget);
      expect(find.text(AppStrings.aiComingSoonHeading), findsOneWidget);
      for (final prompt in AppStrings.aiComingSoonPrompts) {
        expect(find.text(prompt), findsOneWidget);
      }
      expect(find.text(AppStrings.aiAddKey), findsOneWidget);

      final key = find.byKey(const ValueKey<String>('ai_tab_key'));
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pumpAndSettle();
      expect(find.text(_AiTabHarness.keyPage), findsOneWidget);
    });

    testWidgets('with an active key the button manages it', (tester) async {
      final repository = FakeByokRepository()
        ..addConfig(
          const ByokConfigViewData(
            id: 'c1',
            providerName: AiProviderName.anthropic,
            displayName: 'Anthropic',
            selectedModel: 'model',
            hasKey: true,
            isActive: true,
            lastValidationStatus: null,
            lastErrorCode: null,
          ),
          apiKey: 'test-key',
        );
      await _AiTabHarness.pump(tester, repository);

      expect(find.text(AppStrings.aiManageKey), findsOneWidget);
      expect(find.text(AppStrings.aiAddKey), findsNothing);
    });

    testWidgets('large text lays out without overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _AiTabHarness.pump(tester, FakeByokRepository());
      expect(tester.takeException(), isNull);
    });
  });

  group('FeatureOffScreen', () {
    for (final feature in FeatureOff.values) {
      testWidgets('${feature.name} explains the feature and goes home', (
        tester,
      ) async {
        await _AiTabHarness.pump(
          tester,
          FakeByokRepository(),
          home: FeatureOffScreen(feature: feature),
        );

        expect(find.text(feature.title), findsOneWidget);
        expect(find.text(feature.heading), findsOneWidget);
        expect(find.text(feature.body), findsOneWidget);
        for (final chip in feature.chips) {
          expect(find.text(chip), findsOneWidget);
        }

        await tester.tap(
          find.byKey(const ValueKey<String>('feature_off_home')),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.home), findsOneWidget);
      });
    }

    testWidgets('large text lays out without overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _AiTabHarness.pump(
        tester,
        FakeByokRepository(),
        home: const FeatureOffScreen(feature: FeatureOff.progress),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
