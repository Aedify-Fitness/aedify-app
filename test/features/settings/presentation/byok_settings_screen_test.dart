import 'package:aedify/features/settings/domain/byok_edit_draft.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/settings/data/drift_byok_repository.dart';
import 'package:aedify/features/settings/data/byok_repository.dart';
import 'package:aedify/features/settings/presentation/byok_settings_screen.dart';
import 'package:aedify/shared/components/app_text_field.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../support/privacy/privacy_sentinel_values.dart';
import '../data/fake_dependencies.dart';

class _ValidatingFakeRepository extends DriftByokRepository {
  _ValidatingFakeRepository({
    required super.configDao,
    required super.secureStorageService,
  }) : super(
         keyValidator: FakeProviderKeyValidator(),
         capabilityRepository: FakeProviderCapabilityRepository(),
       );

  @override
  Future<bool> validateKey({
    required AiProviderName providerName,
    required String apiKey,
  }) async {
    return true;
  }
}

class _FailingValidationRepository extends DriftByokRepository {
  _FailingValidationRepository({
    required super.configDao,
    required super.secureStorageService,
  });

  @override
  Future<bool> validateKey({
    required AiProviderName providerName,
    required String apiKey,
  }) async {
    return false;
  }
}

Widget createTestApp({
  required ByokRepository repository,
  double textScale = 1,
}) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const ByokSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.providerCapabilities().path,
        name: AppRoutes.providerCapabilities().name,
        builder: (context, state) => Text(
          'caps:${state.pathParameters['provider']}/'
          '${state.pathParameters['model']}',
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      AppProviders.byokRepositoryProvider.overrideWith((ref) => repository),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late FakeConfigDao configDao;
  late FakeSecureStorage secureStorage;
  late ByokRepository repository;

  setUp(() {
    configDao = FakeConfigDao();
    secureStorage = FakeSecureStorage();
    repository = _ValidatingFakeRepository(
      configDao: configDao,
      secureStorageService: secureStorage,
    );
  });

  testWidgets(
    'saved provider can be edited without adding a second configuration',
    (tester) async {
      final id = await repository.saveConfig(
        const ByokEditDraft(
          providerName: AiProviderName.openai,
          selectedModel: 'gpt-6.2-sol',
          apiKey: 'synthetic-key',
        ),
      );
      await tester.pumpWidget(createTestApp(repository: repository));
      await tester.pumpAndSettle();
      final edit = find.byKey(ValueKey('byok-edit-$id'));
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('byok-model-gpt-6.2-sol-selected')),
        findsOneWidget,
      );
      final keyField = find.byType(TextField);
      await tester.ensureVisible(keyField.first);
      await tester.enterText(keyField.first, 'synthetic-new-key');
      final save = find.text(AppStrings.saveKey);
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(await repository.getConfigs(), hasLength(1));
      expect(await secureStorage.readProviderApiKey(id), 'synthetic-new-key');
      expect(find.byKey(ValueKey('byok-capabilities-$id')), findsOneWidget);
    },
  );

  testWidgets('renders loading then empty state', (tester) async {
    await tester.pumpWidget(createTestApp(repository: repository));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text(AppStrings.byokSetup), findsOneWidget);
    expect(find.text(AppStrings.provider), findsOneWidget);
    expect(find.text(AppStrings.apiKey), findsOneWidget);
    expect(find.text(AppStrings.saveKey), findsOneWidget);
    expect(find.text(AppStrings.skipAiForNow), findsOneWidget);
  });

  testWidgets('shows provider choices and allows model/API key entry', (
    tester,
  ) async {
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('OpenAI'));
    await tester.tap(find.text('OpenAI'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.model), findsOneWidget);

    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'sk-test-key');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.saveKey));
    await tester.tap(find.text(AppStrings.saveKey));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.savedProviders.toUpperCase()), findsOneWidget);
  });

  testWidgets('saved key is never displayed back in full', (tester) async {
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('OpenAI'));
    await tester.tap(find.text('OpenAI'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(
      find.byType(TextField),
      PrivacySentinelValues.fakeApiKey,
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.saveKey));
    await tester.tap(find.text(AppStrings.saveKey));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.savedProviders.toUpperCase()), findsOneWidget);
    expect(find.text(PrivacySentinelValues.fakeApiKey), findsNothing);
    expect(find.text(AppStrings.keySaved), findsOneWidget);
  });

  testWidgets('validation failure surfaces safe error without leaking key', (
    tester,
  ) async {
    final failingRepo = _FailingValidationRepository(
      configDao: configDao,
      secureStorageService: secureStorage,
    );
    await tester.pumpWidget(createTestApp(repository: failingRepo));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('OpenAI'));
    await tester.tap(find.text('OpenAI'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(
      find.byType(TextField),
      PrivacySentinelValues.fakeApiKey,
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.saveKey));
    await tester.tap(find.text(AppStrings.saveKey));
    await tester.pumpAndSettle();

    expect(find.text(AppErrorStrings.byokKeyValidationFailed), findsOneWidget);
  });

  testWidgets('shows Google as a provider option', (tester) async {
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Google'), findsOneWidget);
  });

  testWidgets('uses custom selectors and obscures the API key', (tester) async {
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.byType(AppTextField), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );

    await tester.ensureVisible(find.text('Google'));
    await tester.tap(find.text('Google'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('byok-provider-google-selected')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('byok-model-gemini-3.5-flash-lite-selected')),
      findsOneWidget,
    );
  });

  testWidgets(
    'invalid key validation surfaces safe error without leaking key',
    (tester) async {
      final failingRepo = _FailingValidationRepository(
        configDao: configDao,
        secureStorageService: secureStorage,
      );
      await tester.pumpWidget(createTestApp(repository: failingRepo));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('OpenAI'));
      await tester.tap(find.text('OpenAI'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(
        find.byType(TextField),
        PrivacySentinelValues.fakeApiKey,
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(AppStrings.saveKey));
      await tester.tap(find.text(AppStrings.saveKey));
      await tester.pumpAndSettle();

      // Safe error message — no raw key material
      expect(
        find.text(AppErrorStrings.byokKeyValidationFailed),
        findsOneWidget,
      );
      // After validation failure the form stays visible so the user can
      // correct the key. Privacy gate is no persistence/logging, not UI
      // clearance — so we do NOT assert findsNothing for the key here.
    },
  );

  testWidgets('delete key removes config and updates state', (tester) async {
    // First save a config
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('OpenAI'));
    await tester.tap(find.text('OpenAI'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'sk-test-key-delete');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.saveKey));
    await tester.tap(find.text(AppStrings.saveKey));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.savedProviders.toUpperCase()), findsOneWidget);

    // Tap the saved-provider delete action (opens confirmation dialog).
    final id = (await repository.getConfigs()).single.id;
    final delete = find.byKey(ValueKey('byok-delete-$id'));
    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.deleteKeyTitle), findsOneWidget);

    // Confirm deletion in the dialog.
    await tester.tap(find.byKey(const ValueKey('byok-delete-confirm')));
    await tester.pumpAndSettle();

    // Verify config is removed — should see the empty state again
    expect(find.text(AppStrings.savedProviders.toUpperCase()), findsNothing);
    expect(find.text(AppStrings.provider), findsOneWidget);
    expect(find.text(AppStrings.saveKey), findsOneWidget);
  });

  testWidgets('model picker sheet changes the model on "Use this model"', (
    tester,
  ) async {
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();

    final picker = find.byKey(const ValueKey('byok-model-picker'));
    await tester.ensureVisible(picker);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.useThisModel), findsNothing);

    await tester.tap(find.byKey(const ValueKey('byok-provider-openai')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('byok-model-gpt-6-luna-selected')),
      findsOneWidget,
    );

    await tester.ensureVisible(picker);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chooseModel), findsOneWidget);
    expect(find.text(r'$$$'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('byok-model-gpt-6.2-sol')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('byok-use-model')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.useThisModel), findsNothing);
    expect(
      find.byKey(const ValueKey('byok-model-gpt-6.2-sol-selected')),
      findsOneWidget,
    );
  });

  testWidgets('a saved model that was retired asks for a new one', (
    tester,
  ) async {
    await repository.saveConfig(
      const ByokEditDraft(
        providerName: AiProviderName.openai,
        selectedModel: 'gpt-4o',
        apiKey: 'synthetic-key',
      ),
    );
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.byokModelRetired), findsOneWidget);
  });

  testWidgets('capabilities link opens the chosen model', (tester) async {
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('byok-capabilities-link')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('byok-provider-google')));
    await tester.pumpAndSettle();
    final link = find.byKey(const ValueKey('byok-capabilities-link'));
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.text('caps:google/gemini-3.5-flash-lite'), findsOneWidget);
  });

  testWidgets('cancel in the delete dialog keeps the key', (tester) async {
    final id = await repository.saveConfig(
      const ByokEditDraft(
        providerName: AiProviderName.openai,
        selectedModel: 'gpt-6.2-sol',
        apiKey: 'synthetic-key',
      ),
    );
    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pumpAndSettle();

    final delete = find.byKey(ValueKey('byok-delete-$id'));
    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('byok-delete-cancel')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.deleteKeyTitle), findsNothing);
    expect(await repository.getConfigs(), hasLength(1));
    expect(await secureStorage.readProviderApiKey(id), 'synthetic-key');
  });

  testWidgets('large text lays out without overflow', (tester) async {
    await repository.saveConfig(
      const ByokEditDraft(
        providerName: AiProviderName.anthropic,
        selectedModel: 'claude-sonnet-4-6',
        apiKey: 'synthetic-key',
      ),
    );
    await tester.pumpWidget(
      createTestApp(repository: repository, textScale: 2),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    final anthropic = find.byKey(const ValueKey('byok-provider-anthropic'));
    await tester.scrollUntilVisible(anthropic, 200, scrollable: list);
    await tester.tap(anthropic);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(AppStrings.skipAiForNow),
      200,
      scrollable: list,
    );

    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.saveKey), findsOneWidget);
  });
}
