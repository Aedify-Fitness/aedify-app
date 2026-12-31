import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/application/generation_providers.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_infrastructure/presentation/ai_operation_sheet.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Runs one generation in a sheet, from any of the generator's screens.
abstract final class GenerationFlow {
  static Future<void> openForm(
    BuildContext context, {
    GenerationScope scope = GenerationScope.today,
    String? fromProgrammeId,
  }) => context.pushNamed(
    AppRoutes.generate().name,
    queryParameters: {
      if (scope == GenerationScope.programme)
        AppRoutes.generateScopeQuery: AppRoutes.generateProgrammeScope,
      AppRoutes.generateFromQuery: ?fromProgrammeId,
    },
  );

  /// True once a checked draft is ready for review. Closing the sheet, a
  /// failure or a cancel leaves the earlier draft, if any, as it was.
  static Future<bool> run(
    BuildContext context,
    WidgetRef ref,
    GenerationRequest request,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final operations = ref.read(
      AppProviders.aiOperationControllerProvider.notifier,
    );
    final drafts = ref.read(GenerationProviders.draft.notifier);
    operations.reset();
    // Not awaited: the sheet follows the run and can stop it.
    final started = operations.start(drafts.operationFor(request));
    final wantsReview = await AiOperationSheet.show(
      context,
      ref,
      title: request.isProgramme
          ? AiGenerationStrings.buildingProgramme
          : AiGenerationStrings.buildingWorkout,
    );
    if (!wantsReview) return false;
    await started;
    if (!context.mounted) return false;
    final state = ref.read(AppProviders.aiOperationControllerProvider);
    final outcome = state.outcome;
    if (outcome is! AiReviewOutcome) return false;
    try {
      await drafts.accept(outcome, request, state.target);
      return true;
    } on Object {
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text(AiGenerationStrings.openFailed)),
        );
      }
      return false;
    }
  }
}
