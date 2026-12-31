import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/feature_flags/feature_flags.dart';
import 'package:aedify/features/settings/application/settings_summary_providers.dart';
import 'package:aedify/features/settings/data/provider_capability_repository.dart';
import 'package:aedify/features/settings/domain/byok_config_view_data.dart';
import 'package:aedify/features/settings/domain/byok_model_option.dart';
import 'package:aedify/features/settings/domain/provider_capability_view_data.dart';
import 'package:aedify/features/settings/presentation/provider_capability_screen.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:aedify/shared/domain/provider_validation_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCapabilityRepository implements ProviderCapabilityRepository {
  const _FakeCapabilityRepository(this.capability);

  final ProviderCapabilityViewData? capability;

  @override
  Future<void> clearCapability({
    required AiProviderName providerName,
    required String modelName,
  }) async {}

  @override
  Future<ProviderCapabilityViewData?> getCapability({
    required AiProviderName providerName,
    required String modelName,
  }) async => capability;

  @override
  Future<void> saveCapability(ProviderCapabilityViewData capability) async {}
}

ProviderCapabilityViewData _capability({
  bool text = true,
  bool image = false,
  bool json = true,
  bool streaming = false,
}) => ProviderCapabilityViewData(
  providerName: AiProviderName.openai,
  modelName: 'gpt-6.2-sol',
  supportsTextInput: text,
  supportsImageInput: image,
  supportsJsonSchemaMode: json,
  supportsStreaming: streaming,
  supportsToolCalling: true,
  maxContextTokens: 128000,
  maxOutputTokens: 4096,
  maxImagesPerRequest: 4,
  checkedAt: DateTime(2026, 7, 24, 10, 30),
);

const _option = ByokModelOption(
  id: 'gpt-6.2-sol',
  displayName: 'GPT-6.2 Sol',
  inputCostPer1kTokens: 0.0025,
  outputCostPer1kTokens: 0.01,
);

const _validConfig = ByokConfigViewData(
  id: 'c1',
  providerName: AiProviderName.openai,
  displayName: null,
  selectedModel: 'gpt-6.2-sol',
  hasKey: true,
  isActive: true,
  lastValidationStatus: ProviderValidationStatus.valid,
  lastErrorCode: null,
);

Future<void> _pump(
  WidgetTester tester,
  ProviderCapabilityViewData? capability, {
  bool physique = false,
  ByokConfigViewData? config = _validConfig,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        AppProviders.providerCapabilityRepositoryProvider.overrideWith(
          (ref) => _FakeCapabilityRepository(capability),
        ),
        AppProviders.featureFlagsProvider.overrideWithValue(
          FeatureFlags(physiqueAnalysisEnabled: physique),
        ),
        SettingsSummaryProviders.modelSummaryProvider.overrideWith(
          (ref, key) async => (option: _option, config: config),
        ),
      ],
      child: const MaterialApp(
        home: ProviderCapabilityScreen(
          providerName: 'openai',
          modelName: 'gpt-6.2-sol',
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _state(String id, bool available) => find.byKey(
  ValueKey(
    'provider-capability-$id-${available ? 'available' : 'unavailable'}',
  ),
);

void main() {
  testWidgets('maps capabilities to app features with the gate rules', (
    tester,
  ) async {
    await _pump(tester, _capability(streaming: true));

    expect(_state('workout-generation', true), findsOneWidget);
    expect(_state('programme-generation', true), findsOneWidget);
    expect(_state('trainer-chat', true), findsOneWidget);
    expect(_state('screenshot-import', false), findsOneWidget);
    expect(_state('physique-analysis', false), findsOneWidget);
    expect(find.text(AppStrings.capStreamingReplies), findsOneWidget);
    expect(find.text(AppStrings.capNeedsImage), findsNWidgets(2));
  });

  testWidgets('no JSON schema mode blocks generation features', (tester) async {
    await _pump(tester, _capability(json: false, image: true), physique: true);

    expect(_state('workout-generation', false), findsOneWidget);
    expect(_state('programme-generation', false), findsOneWidget);
    expect(find.text(AppStrings.capNeedsStructuredOutput), findsNWidgets(2));
    expect(_state('screenshot-import', true), findsOneWidget);
    expect(_state('physique-analysis', true), findsOneWidget);
  });

  testWidgets('physique analysis reads off by default when its flag is off', (
    tester,
  ) async {
    await _pump(tester, _capability(image: true));

    expect(_state('physique-analysis', false), findsOneWidget);
    expect(find.text(AppStrings.capOptionalOff), findsOneWidget);
  });

  testWidgets('shows model name, key status and cost per workout', (
    tester,
  ) async {
    await _pump(tester, _capability());

    expect(find.text(AppStrings.providerCapabilityTitle), findsOneWidget);
    expect(find.text('GPT-6.2 Sol'), findsOneWidget);
    expect(find.text(AppStrings.keyValid), findsOneWidget);
    expect(
      find.byKey(const ValueKey('provider-capability-cost')),
      findsOneWidget,
    );
    expect(find.text(_option.estimatedCostPerWorkout), findsOneWidget);
  });

  testWidgets('unknown capability shows retry, not feature rows', (
    tester,
  ) async {
    await _pump(tester, null, config: null);

    expect(find.text(AppStrings.providerCapabilityUnavailable), findsOneWidget);
    expect(find.text(AppStrings.retry), findsOneWidget);
    expect(_state('trainer-chat', true), findsNothing);
    expect(find.text(AppStrings.keyValid), findsNothing);
  });
}
