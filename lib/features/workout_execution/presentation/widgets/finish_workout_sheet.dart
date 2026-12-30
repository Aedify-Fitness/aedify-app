import 'package:aedify/features/workout_execution/domain/session_complete_summary.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/presentation/finish_workout_strings.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_complete_layout.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// "Finish early?" sheet (ExitSheet.dc.html): logged-set summary, Time /
/// Sets / Volume, an optional reason, Finish and save, Keep training and
/// Discard. [onPause] adds a "Pause and leave" link (back / swipe entry).
class FinishWorkoutSheet extends StatefulWidget {
  const FinishWorkoutSheet({
    super.key,
    required this.session,
    required this.unit,
    required this.onFinish,
    required this.onKeepTraining,
    required this.onDiscard,
    this.onPause,
  });

  /// The session with its elapsed duration filled in.
  final WorkoutRunnerSessionViewData session;
  final PreferredUnit unit;

  /// Saves the session; receives the selected reason, if any.
  final ValueChanged<String?> onFinish;
  final VoidCallback onKeepTraining;
  final VoidCallback onDiscard;
  final VoidCallback? onPause;

  static const reasons = [
    AppStrings.finishEarlyReasonOutOfTime,
    AppStrings.finishEarlyReasonInjuryPain,
    AppStrings.finishEarlyReasonEquipmentIssue,
    AppStrings.finishEarlyReasonTooTired,
  ];

  @override
  State<FinishWorkoutSheet> createState() => _FinishWorkoutSheetState();
}

class _FinishWorkoutSheetState extends State<FinishWorkoutSheet> {
  String? _reason;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final summary = SessionCompleteSummary.from(widget.session);
    final allLogged =
        summary.totalSets > 0 && summary.completedSets == summary.totalSets;
    return AppSheetPanel(
      key: const ValueKey('finish_workout_sheet'),
      title: allLogged
          ? FinishWorkoutStrings.allLoggedTitle
          : FinishWorkoutStrings.title,
      subtitle: allLogged
          ? FinishWorkoutStrings.allLoggedMessage
          : FinishWorkoutStrings.message(
              summary.completedSets,
              summary.totalSets,
            ),
      children: [
        _StatRow(
          stats: [
            (
              FinishWorkoutStrings.time,
              SessionCompleteFormat.duration(summary.durationSeconds),
            ),
            (FinishWorkoutStrings.sets, '${summary.completedSets}'),
            (
              FinishWorkoutStrings.volume,
              SessionCompleteFormat.volume(summary.volumeKg, widget.unit),
            ),
          ],
        ),
        if (!allLogged)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                FinishWorkoutStrings.reason,
                style: AppTextStyles.labelMd.copyWith(color: cs.onSurface),
              ),
              AppWhiteSpace.hSm,
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final reason in FinishWorkoutSheet.reasons)
                    _ReasonChip(
                      label: reason,
                      selected: _reason == reason,
                      onTap: () => setState(
                        () => _reason = _reason == reason ? null : reason,
                      ),
                    ),
                ],
              ),
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              key: const ValueKey('finish_workout_save'),
              onPressed: () => widget.onFinish(_reason),
              style: AppPillButtons.primary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size.fromHeight(AppFinishWorkoutTokens.primaryHeight),
                ),
              ),
              child: const Text(FinishWorkoutStrings.finishAndSave),
            ),
            AppWhiteSpace.hSm,
            FilledButton(
              key: const ValueKey('finish_workout_keep'),
              onPressed: widget.onKeepTraining,
              style: AppPillButtons.secondary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size.fromHeight(AppFinishWorkoutTokens.secondaryHeight),
                ),
              ),
              child: const Text(FinishWorkoutStrings.keepTraining),
            ),
            if (widget.onPause case final onPause?) ...[
              AppWhiteSpace.hXs,
              _TextAction(
                key: const ValueKey('finish_workout_pause'),
                label: FinishWorkoutStrings.pause,
                color: cs.onSurface,
                onPressed: onPause,
              ),
            ],
            _TextAction(
              key: const ValueKey('finish_workout_discard'),
              label: FinishWorkoutStrings.discard,
              color: context.semanticColors.ember,
              onPressed: widget.onDiscard,
            ),
          ],
        ),
      ],
    );
  }
}

/// Three summary tiles; stacked when text is large.
class _StatRow extends StatelessWidget {
  const _StatRow({required this.stats});

  final List<(String, String)> stats;

  @override
  Widget build(BuildContext context) {
    final large =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.md) >
        AppFontSizes.md * AppFinishWorkoutTokens.largeTextScale;
    final tiles = [
      for (final (label, value) in stats) _StatTile(label: label, value: value),
    ];
    if (large) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(height: AppFinishWorkoutTokens.tileGap),
            tiles[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: AppFinishWorkoutTokens.tileGap),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      label: '$label, $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppFinishWorkoutTokens.tilePadding),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(
            AppFinishWorkoutTokens.tileRadius,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTextStyles.labelSm.copyWith(
                fontSize: AppFontSizes.xs,
                fontWeight: FontWeight.w400,
                color: cs.onSurfaceVariant,
              ),
            ),
            AppWhiteSpace.hXxs,
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: AppTextStyles.titleMd.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: selected ? cs.onPrimary : cs.onSurface,
          backgroundColor: selected ? cs.primary : cs.surfaceContainerLowest,
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          textStyle: AppTextStyles.labelSm.copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
          shape: StadiumBorder(
            side: selected
                ? BorderSide.none
                : BorderSide(color: context.semanticColors.line),
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

class _TextAction extends StatelessWidget {
  const _TextAction({
    super.key,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      minimumSize: const Size.fromHeight(AppFinishWorkoutTokens.textHeight),
      textStyle: AppTextStyles.labelMd.copyWith(fontWeight: FontWeight.w600),
    ),
    child: Text(label),
  );
}
