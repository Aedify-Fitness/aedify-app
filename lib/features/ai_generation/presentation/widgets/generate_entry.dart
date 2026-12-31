import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the generator. Takes no space while AI is switched off.
class GenerateEntryButton extends ConsumerWidget {
  const GenerateEntryButton({
    super.key,
    required this.label,
    required this.scope,
    this.padding = EdgeInsets.zero,
  });

  final String label;
  final GenerationScope scope;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(AppProviders.featureFlagsProvider).aiEnabled) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: padding,
      child: FilledButton(
        style: AppPillButtons.secondary(context),
        onPressed: () => GenerationFlow.openForm(context, scope: scope),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
