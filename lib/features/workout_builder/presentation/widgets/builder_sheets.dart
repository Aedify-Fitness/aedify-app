import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/components/app_text_field.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Rest durations offered by [RestPickerSheet], in seconds.
abstract final class BuilderRestOptions {
  static const List<int> seconds = [0, 30, 45, 60, 90, 120, 150, 180, 240, 300];
}

/// Picks one rest duration; pops the chosen seconds.
class RestPickerSheet extends StatelessWidget {
  const RestPickerSheet({
    super.key,
    required this.title,
    this.subtitle,
    this.selected,
  });

  final String title;
  final String? subtitle;
  final int? selected;

  static Future<int?> show(
    BuildContext context, {
    required String title,
    String? subtitle,
    int? selected,
  }) => AppSheetPanel.show<int>(
    context,
    RestPickerSheet(title: title, subtitle: subtitle, selected: selected),
  );

  @override
  Widget build(BuildContext context) => AppSheetPanel(
    title: title,
    subtitle: subtitle,
    children: [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final seconds in BuilderRestOptions.seconds)
            BuilderChoicePill(
              key: ValueKey('builder_rest_option_$seconds'),
              label: seconds == 0
                  ? WorkoutBuilderStrings.restOff
                  : WorkoutBuilderStrings.clock(seconds),
              selected: seconds == selected,
              onTap: () => context.pop(seconds),
            ),
        ],
      ),
    ],
  );
}

/// Pill used for single-choice options in builder sheets.
class BuilderChoicePill extends StatelessWidget {
  const BuilderChoicePill({
    super.key,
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
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: selected ? cs.surface : cs.onSurface,
            backgroundColor: selected
                ? cs.onSurface
                : cs.surfaceContainerLowest,
            minimumSize: const Size(
              AppSizing.minTouchTarget,
              AppSizing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppLibraryTokens.chipHorizontal,
            ),
            textStyle: AppTextStyles.labelMd.copyWith(inherit: false),
            shape: StadiumBorder(
              side: selected
                  ? BorderSide.none
                  : BorderSide(color: context.semanticColors.line),
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

/// Focus and rest between exercises, moved off the builder page.
class WorkoutSettingsSheet extends StatefulWidget {
  const WorkoutSettingsSheet({
    super.key,
    required this.focus,
    required this.restBetweenSeconds,
    required this.onFocusChanged,
    required this.onRestChanged,
  });

  final String focus;
  final int? restBetweenSeconds;
  final ValueChanged<String> onFocusChanged;
  final ValueChanged<int?> onRestChanged;

  static Future<void> show(
    BuildContext context, {
    required String focus,
    required int? restBetweenSeconds,
    required ValueChanged<String> onFocusChanged,
    required ValueChanged<int?> onRestChanged,
  }) => AppSheetPanel.show<void>(
    context,
    WorkoutSettingsSheet(
      focus: focus,
      restBetweenSeconds: restBetweenSeconds,
      onFocusChanged: onFocusChanged,
      onRestChanged: onRestChanged,
    ),
  );

  @override
  State<WorkoutSettingsSheet> createState() => _WorkoutSettingsSheetState();
}

class _WorkoutSettingsSheetState extends State<WorkoutSettingsSheet> {
  late final _focus = TextEditingController(text: widget.focus);
  late final _rest = TextEditingController(
    text: widget.restBetweenSeconds?.toString() ?? '',
  );

  @override
  void dispose() {
    _focus.dispose();
    _rest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: AppSheetPanel(
      title: WorkoutBuilderStrings.workoutSettings,
      children: [
        AppTextField(
          key: const ValueKey('builder_settings_focus'),
          labelText: AppStrings.workoutFocus,
          hintText: AppStrings.workoutFocusHint,
          controller: _focus,
          onChanged: widget.onFocusChanged,
        ),
        AppTextField(
          key: const ValueKey('builder_settings_rest'),
          labelText: AppStrings.workoutRestLabel,
          hintText: AppStrings.defaultRestHint,
          controller: _rest,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (value) => widget.onRestChanged(int.tryParse(value)),
        ),
        FilledButton(
          key: const ValueKey('builder_settings_done'),
          style: AppPillButtons.primary(context),
          onPressed: () => context.pop(),
          child: const Text(AppStrings.done),
        ),
      ],
    ),
  );
}
