import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/features/workout_builder/domain/superset_settings.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_exercise_draft.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_exercise_cards.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_sheets.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Superset letters, in the order groups first appear in the workout.
abstract final class SupersetLetters {
  static const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  static String at(int index) => index < _alphabet.length
      ? _alphabet[index]
      : '${_alphabet[index % _alphabet.length]}${index ~/ _alphabet.length}';

  static Map<String, String> of(List<WorkoutBuilderExerciseDraft> exercises) {
    final letters = <String, String>{};
    for (final e in exercises) {
      final id = e.supersetGroupId;
      if (id != null && !letters.containsKey(id)) {
        letters[id] = at(letters.length);
      }
    }
    return letters;
  }
}

/// Full-page picker that links exercises as a new superset (design
/// `SupersetSelect`). Writes through to the builder controller on Link.
class MakeSupersetScreen extends ConsumerStatefulWidget {
  const MakeSupersetScreen({super.key, required this.builderKey});

  final ({WorkoutBuilderMode mode, String? savedWorkoutId}) builderKey;

  @override
  ConsumerState<MakeSupersetScreen> createState() => _MakeSupersetScreenState();
}

class _MakeSupersetScreenState extends ConsumerState<MakeSupersetScreen> {
  final _selected = <String>{};
  SupersetSettings _settings = SupersetSettings.defaults;
  bool _roundsTouched = false;

  void _toggle(WorkoutBuilderExerciseDraft e) {
    setState(() {
      if (!_selected.remove(e.id)) _selected.add(e.id);
      if (!_roundsTouched) {
        final exercises = _exercises();
        final picked = exercises.where((x) => _selected.contains(x.id));
        final most = picked
            .map((x) => BuilderExerciseSummary.working(x).length)
            .fold<int>(0, (a, b) => a > b ? a : b);
        _settings = _settings.copyWith(
          rounds: most == 0
              ? SupersetSettings.defaultRounds
              : most.clamp(1, SupersetSettings.maxRounds),
        );
      }
    });
  }

  List<WorkoutBuilderExerciseDraft> _exercises() =>
      ref
          .read(
            AppProviders.workoutBuilderControllerProvider(widget.builderKey),
          )
          .asData
          ?.value
          .draft
          .exercises ??
      const [];

  void _rounds(int delta) => setState(() {
    _roundsTouched = true;
    _settings = _settings.copyWith(
      rounds: (_settings.rounds + delta).clamp(1, SupersetSettings.maxRounds),
    );
  });

  Future<void> _pickRest({required bool afterRound}) async {
    final picked = await RestPickerSheet.show(
      context,
      title: afterRound
          ? WorkoutBuilderStrings.restAfterRound
          : WorkoutBuilderStrings.restBetween,
      selected: afterRound
          ? _settings.restAfterRoundSeconds
          : _settings.restBetweenSeconds,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _settings = afterRound
          ? _settings.copyWith(restAfterRoundSeconds: picked)
          : _settings.copyWith(restBetweenSeconds: picked);
    });
  }

  Future<void> _link(List<WorkoutBuilderExerciseDraft> exercises) async {
    final ids = [
      for (final e in exercises)
        if (_selected.contains(e.id)) e.id,
    ];
    if (ids.length < 2) return;
    await ref
        .read(
          AppProviders.workoutBuilderControllerProvider(
            widget.builderKey,
          ).notifier,
        )
        .createSupersetWithSettings(ids, _settings);
    if (mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final exercises =
        ref
            .watch(
              AppProviders.workoutBuilderControllerProvider(widget.builderKey),
            )
            .asData
            ?.value
            .draft
            .exercises ??
        const <WorkoutBuilderExerciseDraft>[];
    final letters = SupersetLetters.of(exercises);
    final nextLetter = SupersetLetters.at(letters.length);
    final cs = context.colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                key: const ValueKey('make_superset_list'),
                padding: const EdgeInsets.all(AppBuilderTokens.pagePadding),
                children: [
                  const AppPageHeader(
                    title: WorkoutBuilderStrings.makeSuperset,
                  ),
                  const SizedBox(height: AppBuilderTokens.sectionGap),
                  Text(
                    WorkoutBuilderStrings.supersetIntro,
                    style: AppTextStyles.bodyMd.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppBuilderTokens.sectionGap),
                  for (var i = 0; i < exercises.length; i++) ...[
                    _SelectRow(
                      exercise: exercises[i],
                      number: i + 1,
                      lockedLetter: letters[exercises[i].supersetGroupId],
                      selected: _selected.contains(exercises[i].id),
                      onTap: () => _toggle(exercises[i]),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  _SettingsCard(
                    settings: _settings,
                    onRounds: _rounds,
                    onRestAfter: () => _pickRest(afterRound: true),
                    onRestBetween: () => _pickRest(afterRound: false),
                  ),
                ],
              ),
            ),
            _Footer(
              count: _selected.length,
              letter: nextLetter,
              onLink: () => _link(exercises),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectRow extends StatelessWidget {
  const _SelectRow({
    required this.exercise,
    required this.number,
    required this.lockedLetter,
    required this.selected,
    required this.onTap,
  });

  final WorkoutBuilderExerciseDraft exercise;
  final int number;
  final String? lockedLetter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final locked = lockedLetter != null;
    final radius = BorderRadius.circular(AppBuilderTokens.rowRadius);
    final side = selected
        ? BorderSide(
            color: semantic.blueText,
            width: AppBuilderTokens.selectBorder,
          )
        : locked
        ? BorderSide.none
        : BorderSide(color: semantic.line);
    final row = Semantics(
      checked: locked ? null : selected,
      enabled: !locked,
      child: Material(
        color: locked ? cs.surface : cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: radius, side: side),
        child: InkWell(
          key: ValueKey('make_superset_row_${exercise.id}'),
          borderRadius: radius,
          onTap: locked ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppBuilderTokens.rowHorizontal,
              vertical: AppBuilderTokens.rowVertical,
            ),
            child: Row(
              children: [
                Container(
                  width: AppBuilderTokens.tagSize,
                  height: AppBuilderTokens.tagSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? cs.primary
                        : locked
                        ? semantic.irisSoft
                        : semantic.surface2,
                    borderRadius: BorderRadius.circular(
                      AppBuilderTokens.tagRadius,
                    ),
                  ),
                  child: Text(
                    '$number',
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? cs.onPrimary
                          : locked
                          ? semantic.iris
                          : cs.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.controlGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.exercise.name,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      Text(
                        locked
                            ? WorkoutBuilderStrings.alreadyIn(lockedLetter!)
                            : BuilderExerciseSummary.collapsed(exercise),
                        style: AppTextStyles.labelSm.copyWith(
                          fontWeight: FontWeight.w400,
                          color: locked ? semantic.iris : cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!locked) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _CheckBox(checked: selected),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (!locked) return row;
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(
        color: semantic.line,
        strokeWidth: AppSizing.strokeWidth,
        dashWidth: AppBuilderTokens.dash,
        gapWidth: AppBuilderTokens.dash,
        borderRadius: AppBuilderTokens.rowRadius,
      ),
      child: row,
    );
  }
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Container(
      width: AppBuilderTokens.checkSize,
      height: AppBuilderTokens.checkSize,
      decoration: BoxDecoration(
        color: checked ? cs.primary : null,
        borderRadius: BorderRadius.circular(AppBuilderTokens.checkRadius),
        border: checked
            ? null
            : Border.all(
                color: context.semanticColors.line,
                width: AppBuilderTokens.selectBorder,
              ),
      ),
      child: checked
          ? Center(
              child: BuilderIcon(
                OutlinedSvgAssets.checkBold,
                color: cs.onPrimary,
                size: AppBuilderTokens.checkIcon,
              ),
            )
          : null,
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.settings,
    required this.onRounds,
    required this.onRestAfter,
    required this.onRestBetween,
  });

  final SupersetSettings settings;
  final ValueChanged<int> onRounds;
  final VoidCallback onRestAfter;
  final VoidCallback onRestBetween;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    String rest(int? seconds) => seconds == null
        ? WorkoutBuilderStrings.restVaries
        : seconds == 0
        ? WorkoutBuilderStrings.clock(0)
        : WorkoutBuilderStrings.clock(seconds);
    return AppGroupCard(
      title: WorkoutBuilderStrings.supersetSettings,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  WorkoutBuilderStrings.rounds,
                  style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
                ),
              ),
              _StepperButton(
                key: const ValueKey('make_superset_rounds_minus'),
                asset: OutlinedSvgAssets.minus,
                tooltip: WorkoutBuilderStrings.fewerRounds,
                onPressed: settings.rounds > 1 ? () => onRounds(-1) : null,
              ),
              SizedBox(
                width: AppBuilderTokens.stepperValue,
                child: Text(
                  '${settings.rounds}',
                  key: const ValueKey('make_superset_rounds_value'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMd.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ),
              _StepperButton(
                key: const ValueKey('make_superset_rounds_plus'),
                asset: OutlinedSvgAssets.plus,
                tooltip: WorkoutBuilderStrings.moreRounds,
                onPressed: settings.rounds < SupersetSettings.maxRounds
                    ? () => onRounds(1)
                    : null,
              ),
            ],
          ),
        ),
        AppGroupRow(
          key: const ValueKey('make_superset_rest_after'),
          label: WorkoutBuilderStrings.restAfterRound,
          value: rest(settings.restAfterRoundSeconds),
          onTap: onRestAfter,
        ),
        AppGroupRow(
          key: const ValueKey('make_superset_rest_between'),
          label: WorkoutBuilderStrings.restBetween,
          value: rest(settings.restBetweenSeconds),
          onTap: onRestBetween,
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    super.key,
    required this.asset,
    required this.tooltip,
    required this.onPressed,
  });

  final String asset;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      fixedSize: const Size.square(AppBuilderTokens.stepperButton),
      minimumSize: const Size.square(AppBuilderTokens.stepperButton),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
    icon: BuilderIcon(
      asset,
      color: onPressed == null
          ? context.colorScheme.onSurfaceVariant
          : context.colorScheme.onSurface,
    ),
  );
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.count,
    required this.letter,
    required this.onLink,
  });

  final int count;
  final String letter;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: context.semanticColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppBuilderTokens.pagePadding,
          vertical: AppSpacing.controlGap,
        ),
        child: Row(
          children: [
            FilledButton(
              key: const ValueKey('make_superset_cancel'),
              style: AppPillButtons.secondary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size(AppSizing.minTouchTarget, AppBuilderTokens.stickyHeight),
                ),
              ),
              onPressed: () => context.pop(),
              child: const Text(AppStrings.cancel),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                key: const ValueKey('make_superset_link'),
                style: AppPillButtons.primary(context).copyWith(
                  minimumSize: const WidgetStatePropertyAll(
                    Size.fromHeight(AppBuilderTokens.stickyHeight),
                  ),
                ),
                onPressed: count >= 2 ? onLink : null,
                child: Text(
                  count >= 2
                      ? WorkoutBuilderStrings.link(count, letter)
                      : WorkoutBuilderStrings.pickTwo,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
