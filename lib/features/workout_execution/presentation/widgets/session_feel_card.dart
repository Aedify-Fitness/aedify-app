import 'package:aedify/features/lift_log/application/workout_history_providers.dart';
import 'package:aedify/features/lift_log/domain/session_feel.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "How did it feel? (optional)": Easy / Good / Hard / Brutal, saved on the
/// finished session as its perceived difficulty. Tapping the selected
/// option again clears it.
class SessionFeelCard extends ConsumerWidget {
  const SessionFeelCard({
    super.key,
    required this.sessionId,
    required this.value,
  });

  final String sessionId;

  /// The stored perceived difficulty.
  final int? value;

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    SessionFeel feel,
  ) async {
    final selected = SessionFeel.fromValue(value) == feel;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final saved = await ref
        .read(
          WorkoutHistoryProviders.feelControllerProvider(sessionId).notifier,
        )
        .save(selected ? null : feel.value);
    if (!saved) {
      messenger?.showSnackBar(
        const SnackBar(content: Text(AppErrorStrings.sessionFeelSaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.colorScheme;
    final saving = ref
        .watch(WorkoutHistoryProviders.feelControllerProvider(sessionId))
        .isLoading;
    final current = SessionFeel.fromValue(value);
    final large =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.md) >
        AppFontSizes.md * AppWorkoutRunnerTokens.largeTextBreakpoint;
    final options = [
      for (final feel in SessionFeel.values)
        _FeelOption(
          key: ValueKey('session_feel_${feel.name}'),
          label: WorkoutHistoryStrings.feelLabel(feel),
          selected: current == feel,
          onTap: saving ? null : () => _select(context, ref, feel),
        ),
    ];
    return Container(
      key: const ValueKey('session_feel_card'),
      padding: const EdgeInsets.all(AppSessionCompleteTokens.cardPadding),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: context.semanticColors.line),
        borderRadius: BorderRadius.circular(
          AppSessionCompleteTokens.cardRadius,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: WorkoutHistoryStrings.feelQuestion,
              children: [
                const TextSpan(text: ' '),
                TextSpan(
                  text: WorkoutHistoryStrings.optional,
                  style: AppTextStyles.bodyMd.copyWith(
                    fontWeight: FontWeight.w500,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            style: AppTextStyles.bodyMd.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: AppSessionCompleteTokens.feelRowGap),
          if (large)
            Wrap(
              spacing: AppSessionCompleteTokens.feelGap,
              runSpacing: AppSessionCompleteTokens.feelGap,
              children: options,
            )
          else
            Row(
              children: [
                for (var i = 0; i < options.length; i++) ...[
                  if (i > 0)
                    const SizedBox(width: AppSessionCompleteTokens.feelGap),
                  Expanded(child: options[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _FeelOption extends StatelessWidget {
  const _FeelOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: selected ? cs.onSurface : cs.surfaceContainerLowest,
          foregroundColor: selected ? cs.surface : cs.onSurface,
          disabledForegroundColor: selected ? cs.surface : cs.onSurface,
          disabledBackgroundColor: selected
              ? cs.onSurface
              : cs.surfaceContainerLowest,
          minimumSize: const Size(
            AppSessionCompleteTokens.feelHeight,
            AppSessionCompleteTokens.feelHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          textStyle: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600),
          shape: StadiumBorder(
            side: BorderSide(color: context.semanticColors.line),
          ),
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
