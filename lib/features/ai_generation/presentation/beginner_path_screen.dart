import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/application/generation_input_mapper.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_controller.dart';
import 'package:aedify/features/ai_infrastructure/presentation/ai_operation_panel.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Beginners choose how their program is built before anything is generated.
/// Both paths are explained here; asking the AI for advice is optional.
class BeginnerPathScreen extends ConsumerStatefulWidget {
  const BeginnerPathScreen({super.key, required this.request});

  final GenerationRequest request;

  @override
  ConsumerState<BeginnerPathScreen> createState() => _BeginnerPathScreenState();
}

class _BeginnerPathScreenState extends ConsumerState<BeginnerPathScreen> {
  /// Whether the run on screen is the advice, not a generation in the sheet.
  bool _isAdvising = false;

  late final AiOperationController _operations = ref.read(
    AppProviders.aiOperationControllerProvider.notifier,
  );

  @override
  void dispose() {
    // After the frame: providers may not change while the tree is torn down.
    if (_isAdvising) Future.microtask(_operations.reset);
    super.dispose();
  }

  void _advise() {
    _operations.reset();
    setState(() => _isAdvising = true);
    const id = AiOperationId.programmeBeginnerChoice;
    _operations.start(
      AiOperationRequest(
        id: id,
        load: () => ref
            .read(AppProviders.aiOperationInputServiceProvider)
            .load(id, GenerationInputMapper.toDraft(widget.request)),
      ),
    );
  }

  Future<void> _choose(BeginnerPath path) async {
    setState(() => _isAdvising = false);
    final request = widget.request.copyWith(
      beginnerPath: path,
      periodisation: null,
    );
    final router = GoRouter.of(context);
    if (await GenerationFlow.run(context, ref, request) && mounted) {
      // Replaces the form as well, so Back from the review leaves the flow.
      router.pop();
      router.pushReplacementNamed(AppRoutes.generateReview().name);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      child: ListView(
        key: const ValueKey('beginner_path'),
        padding: const EdgeInsets.symmetric(
          horizontal: AppAccountTokens.pagePadding,
          vertical: AppAccountTokens.pageTop,
        ),
        children: [
          const AppPageHeader(title: AiGenerationStrings.beginnerTitle),
          AppWhiteSpace.hMd,
          Text(
            AiGenerationStrings.beginnerIntro,
            style: AppTextStyles.bodySm.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          AppWhiteSpace.hLg,
          _PathCard(
            key: const ValueKey('beginner_path_a'),
            title: AiGenerationStrings.pathA,
            body: AiGenerationStrings.pathABody,
            action: AiGenerationStrings.choosePathA,
            onChoose: () => _choose(BeginnerPath.a),
          ),
          AppWhiteSpace.hMd,
          _PathCard(
            key: const ValueKey('beginner_path_b'),
            title: AiGenerationStrings.pathB,
            body: AiGenerationStrings.pathBBody,
            action: AiGenerationStrings.choosePathB,
            onChoose: () => _choose(BeginnerPath.b),
          ),
          AppWhiteSpace.hLg,
          if (_isAdvising)
            _Advice(operations: _operations)
          else
            TextButton(
              key: const ValueKey('beginner_path_advice'),
              onPressed: _advise,
              style: TextButton.styleFrom(
                foregroundColor: context.semanticColors.blueText,
                minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
                textStyle: AppTextStyles.labelMd,
              ),
              child: const Text(AiGenerationStrings.explainPaths),
            ),
        ],
      ),
    ),
  );
}

class _Advice extends ConsumerWidget {
  const _Advice({required this.operations});

  final AiOperationController operations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(AppProviders.aiOperationControllerProvider);
    final text = switch (state.outcome) {
      AiTextOutcome(:final text) => text,
      _ => state.streamedText,
    };
    return ProgrammeCard(
      child: text.isEmpty
          ? AiOperationPanel(
              state: state,
              onConsent: operations.giveConsent,
              onConfirmCost: operations.confirmCost,
              onCancel: operations.cancel,
              onRetry: operations.retry,
              onRepairAgain: operations.requestRepairAgain,
              onOpenSettings: () =>
                  context.pushNamed(AppRoutes.byokSettings().name),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AiGenerationStrings.aiAdvice,
                  style: AppTextStyles.titleMd.copyWith(
                    color: context.colorScheme.onSurface,
                  ),
                ),
                AppWhiteSpace.hSm,
                Text(
                  text,
                  style: AppTextStyles.bodyMd.copyWith(
                    color: context.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
    );
  }
}

class _PathCard extends StatelessWidget {
  const _PathCard({
    super.key,
    required this.title,
    required this.body,
    required this.action,
    required this.onChoose,
  });

  final String title;
  final String body;
  final String action;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) => ProgrammeCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: AppTextStyles.titleMd.copyWith(
            color: context.colorScheme.onSurface,
          ),
        ),
        AppWhiteSpace.hXs,
        Text(
          body,
          style: AppTextStyles.bodySm.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        AppWhiteSpace.hMd,
        FilledButton(
          style: AppPillButtons.secondary(context),
          onPressed: onChoose,
          child: Text(action, textAlign: TextAlign.center),
        ),
      ],
    ),
  );
}
