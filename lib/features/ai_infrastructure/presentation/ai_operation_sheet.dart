import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_infrastructure/presentation/ai_operation_panel.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Follows the current AI run. Closing it stops a run that is still open.
class AiOperationSheet extends ConsumerWidget {
  const AiOperationSheet({super.key, required this.title});

  final String title;

  /// Completes with true when the user wants to review the draft.
  static Future<bool> show(
    BuildContext context,
    WidgetRef ref, {
    required String title,
  }) async {
    final controller = ref.read(
      AppProviders.aiOperationControllerProvider.notifier,
    );
    final review = await AppSheetPanel.show<bool>(
      context,
      AiOperationSheet(title: title),
    );
    controller.cancel();
    return review ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = AppProviders.aiOperationControllerProvider;
    final controller = ref.read(provider.notifier);
    return AppSheetPanel(
      title: title,
      children: [
        AiOperationPanel(
          state: ref.watch(provider),
          onConsent: controller.giveConsent,
          onConfirmCost: controller.confirmCost,
          onCancel: controller.cancel,
          onRetry: controller.retry,
          onRepairAgain: controller.requestRepairAgain,
          onReview: () => context.pop(true),
          onOpenSettings: () {
            final router = GoRouter.of(context);
            context.pop();
            router.pushNamed(AppRoutes.byokSettings().name);
          },
        ),
      ],
    );
  }
}
