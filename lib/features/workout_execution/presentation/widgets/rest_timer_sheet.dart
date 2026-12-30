import 'package:aedify/features/workout_execution/application/rest_timer_preferences.dart';
import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/components/app_switch_card.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// What the rest timer sheet chose.
typedef RestTimerChoice = ({int seconds, bool allRemaining});

/// "Rest timer" (design `ShRestTimer`): pick the rest after this exercise's
/// sets, for every set still to do or just the next one. Vibration and sound
/// are device settings and save at once; the rest applies on Done.
class RestTimerSheet extends ConsumerStatefulWidget {
  const RestTimerSheet({
    super.key,
    required this.currentSeconds,
    required this.inSuperset,
  });

  static const presets = [60, 90, 120, 150, 180, 240];

  final int currentSeconds;
  final bool inSuperset;

  static Future<RestTimerChoice?> show(
    BuildContext context, {
    required int currentSeconds,
    required bool inSuperset,
  }) => AppSheetPanel.show<RestTimerChoice>(
    context,
    RestTimerSheet(currentSeconds: currentSeconds, inSuperset: inSuperset),
  );

  @override
  ConsumerState<RestTimerSheet> createState() => _RestTimerSheetState();
}

class _RestTimerSheetState extends ConsumerState<RestTimerSheet> {
  late int? _seconds = RestTimerSheet.presets.contains(widget.currentSeconds)
      ? widget.currentSeconds
      : null;
  bool _allRemaining = true;

  @override
  Widget build(BuildContext context) {
    final vibrate =
        ref.watch(RestTimerPreferences.vibrateProvider).asData?.value ?? true;
    final sound =
        ref.watch(RestTimerPreferences.soundProvider).asData?.value ?? true;
    final seconds = _seconds;
    return AppSheetPanel(
      title: WorkoutSheetStrings.restTimer,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = AppWorkoutSheetTokens.restColumns.toInt();
            final width =
                (constraints.maxWidth - AppSpacing.sm * (columns - 1)) /
                columns;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final preset in RestTimerSheet.presets)
                  SizedBox(
                    width: width,
                    child: _RestTile(
                      seconds: preset,
                      selected: preset == seconds,
                      onTap: () => setState(() => _seconds = preset),
                    ),
                  ),
              ],
            );
          },
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSwitchCard(
              key: const ValueKey('rest_timer_apply_all'),
              label: WorkoutSheetStrings.applyAll,
              subtitle: widget.inSuperset
                  ? WorkoutSheetStrings.applyAllSuperset
                  : null,
              value: _allRemaining,
              onChanged: (value) => setState(() => _allRemaining = value),
            ),
            AppWhiteSpace.hSm,
            AppSwitchCard(
              key: const ValueKey('rest_timer_vibrate'),
              label: WorkoutSheetStrings.vibrate,
              value: vibrate,
              onChanged: (value) => ref
                  .read(RestTimerPreferences.vibrateProvider.notifier)
                  .set(value),
            ),
            AppWhiteSpace.hSm,
            AppSwitchCard(
              key: const ValueKey('rest_timer_sound'),
              label: WorkoutSheetStrings.sound,
              value: sound,
              onChanged: (value) => ref
                  .read(RestTimerPreferences.soundProvider.notifier)
                  .set(value),
            ),
          ],
        ),
        FilledButton(
          key: const ValueKey('rest_timer_done'),
          style: AppPillButtons.primary(context).copyWith(
            minimumSize: const WidgetStatePropertyAll(
              Size.fromHeight(AppWorkoutSheetTokens.buttonHeight),
            ),
          ),
          onPressed: () => context.pop<RestTimerChoice>(
            seconds == null
                ? null
                : (seconds: seconds, allRemaining: _allRemaining),
          ),
          child: const Text(AppStrings.done),
        ),
      ],
    );
  }
}

class _RestTile extends StatelessWidget {
  const _RestTile({
    required this.seconds,
    required this.selected,
    required this.onTap,
  });

  final int seconds;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: WorkoutSheetStrings.restOption(seconds),
      excludeSemantics: true,
      child: Material(
        key: ValueKey('rest_timer_option_$seconds'),
        color: selected ? cs.primary : cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppWorkoutSheetTokens.restTileRadius,
          ),
          side: selected
              ? BorderSide.none
              : BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppWorkoutSheetTokens.restTileHeight,
            ),
            child: Center(
              child: Text(
                WorkoutSheetStrings.clock(seconds),
                style: AppTextStyles.labelMd.copyWith(
                  fontFamily: AppTextStyles.interTight,
                  fontSize: AppFontSizes.md,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: selected ? cs.onPrimary : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
