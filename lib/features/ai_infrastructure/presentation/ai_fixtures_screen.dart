import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/runner/ai_operation_runner.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_scenario.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/in_memory_ai_records.dart';
import 'package:aedify/features/ai_infrastructure/presentation/ai_operation_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Developer-only. Shows every AI state from canned answers.
class AiFixturesScreen extends ConsumerStatefulWidget {
  const AiFixturesScreen({super.key});

  @override
  ConsumerState<AiFixturesScreen> createState() => _AiFixturesScreenState();
}

class _AiFixturesScreenState extends ConsumerState<AiFixturesScreen> {
  /// Separate from the app's own container, so a fixture run cannot reach the
  /// real provider, key or database.
  ProviderContainer? _container;

  @override
  void dispose() {
    _container?.dispose();
    super.dispose();
  }

  void _run(AiFixtureScenario scenario) {
    final prompts = ref.read(AppProviders.promptBuilderProvider);
    final container = ProviderContainer(
      overrides: [
        AppProviders.aiOperationRunnerProvider.overrideWithValue(
          AiOperationRunner(
            access: FixtureAiProviderAccess(
              scenario.provider(),
              blockedBy: scenario.blockedBy,
            ),
            prompts: prompts,
            recorder: InMemoryAiRunRecorder(),
            consents: InMemoryAiConsentStore(given: {AiConsentType.byokTerms}),
          ),
        ),
      ],
    );
    final old = _container;
    setState(() => _container = container);
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
    container
        .read(AppProviders.aiOperationControllerProvider.notifier)
        .start(scenario.request());
  }

  @override
  Widget build(BuildContext context) {
    final container = _container;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.aiFixturesTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(AppStrings.aiFixturesBody, style: context.textTheme.bodyMedium),
          AppWhiteSpace.hMd,
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final scenario in AiFixtureScenario.values)
                ActionChip(
                  key: ValueKey('fixture-${scenario.name}'),
                  label: Text(scenario.label),
                  onPressed: () => _run(scenario),
                ),
            ],
          ),
          if (container != null) ...[
            AppWhiteSpace.hLg,
            Text(
              AppStrings.aiFixturesResult,
              style: context.textTheme.titleMedium,
            ),
            AppWhiteSpace.hMd,
            UncontrolledProviderScope(
              key: ObjectKey(container),
              container: container,
              child: const _FixtureResult(),
            ),
          ],
        ],
      ),
    );
  }
}

class _FixtureResult extends ConsumerWidget {
  const _FixtureResult();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = AppProviders.aiOperationControllerProvider;
    final controller = ref.read(provider.notifier);
    return AiOperationPanel(
      state: ref.watch(provider),
      onConsent: controller.giveConsent,
      onConfirmCost: controller.confirmCost,
      onCancel: controller.cancel,
      onRetry: controller.retry,
      onRepairAgain: controller.requestRepairAgain,
      onOpenSettings: () => context.pushNamed(AppRoutes.byokSettings().name),
    );
  }
}
