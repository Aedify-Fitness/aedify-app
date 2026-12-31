import 'package:aedify/features/bodymap/application/bodymap_body_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/features/exercise_library/custom_exercise_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Muscles chosen in [CustomExerciseMusclesSheet].
typedef CustomExerciseMuscles = ({
  Set<BodymapBucket> primary,
  Set<BodymapBucket> secondary,
});

/// Chooses primary and secondary muscles, with the body figure (front and
/// back) updating as muscles are picked. Returns the choice on Done.
class CustomExerciseMusclesSheet extends StatefulWidget {
  const CustomExerciseMusclesSheet({
    super.key,
    required this.primary,
    required this.secondary,
  });

  final Set<BodymapBucket> primary;
  final Set<BodymapBucket> secondary;

  static Future<CustomExerciseMuscles?> show(
    BuildContext context, {
    required Set<BodymapBucket> primary,
    required Set<BodymapBucket> secondary,
  }) => AppSheetPanel.show<CustomExerciseMuscles>(
    context,
    CustomExerciseMusclesSheet(primary: primary, secondary: secondary),
  );

  @override
  State<CustomExerciseMusclesSheet> createState() =>
      _CustomExerciseMusclesSheetState();
}

class _CustomExerciseMusclesSheetState
    extends State<CustomExerciseMusclesSheet> {
  late final Set<BodymapBucket> _primary = {...widget.primary};
  late final Set<BodymapBucket> _secondary = {
    ...widget.secondary.difference(widget.primary),
  };

  void _togglePrimary(BodymapBucket bucket) => setState(() {
    if (!_primary.remove(bucket)) {
      _primary.add(bucket);
      _secondary.remove(bucket);
    }
  });

  void _toggleSecondary(BodymapBucket bucket) => setState(() {
    if (!_secondary.remove(bucket)) _secondary.add(bucket);
  });

  @override
  Widget build(BuildContext context) {
    final label = CustomExerciseStrings.bodyFigure(
      primary: [for (final b in _primary) b.label],
      secondary: [for (final b in _secondary) b.label],
    );
    return AppSheetPanel(
      title: CustomExerciseStrings.musclesWorked,
      subtitle: CustomExerciseStrings.musclesSheetSubtitle,
      children: [
        Semantics(
          label: label,
          child: ExcludeSemantics(
            child: Row(
              children: [
                for (final side in BodymapViewSide.values)
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, _) => BodymapFigure(
                        side: side,
                        body: ref.watch(BodymapBodyProvider.body),
                        primary: _primary,
                        secondary: _secondary,
                        height: AppCustomExerciseEditorTokens.sheetFigureHeight,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        _ChipGroup(
          title: AppStrings.primary,
          hint: _primary.isEmpty ? CustomExerciseStrings.primaryHint : null,
          keyPrefix: 'custom_exercise_primary',
          buckets: BodymapBucket.values,
          selected: _primary,
          secondaryTone: false,
          onToggle: _togglePrimary,
        ),
        _ChipGroup(
          title: AppStrings.secondary,
          keyPrefix: 'custom_exercise_secondary',
          buckets: [
            for (final bucket in BodymapBucket.values)
              if (!_primary.contains(bucket)) bucket,
          ],
          selected: _secondary,
          secondaryTone: true,
          onToggle: _toggleSecondary,
        ),
        FilledButton(
          key: const ValueKey('custom_exercise_muscles_done'),
          style: AppPillButtons.primary(context),
          onPressed: () => context.pop<CustomExerciseMuscles>((
            primary: {..._primary},
            secondary: {..._secondary},
          )),
          child: const Text(CustomExerciseStrings.done),
        ),
      ],
    );
  }
}

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({
    required this.title,
    required this.keyPrefix,
    required this.buckets,
    required this.selected,
    required this.secondaryTone,
    required this.onToggle,
    this.hint,
  });

  final String title;
  final String? hint;
  final String keyPrefix;
  final List<BodymapBucket> buckets;
  final Set<BodymapBucket> selected;
  final bool secondaryTone;
  final ValueChanged<BodymapBucket> onToggle;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTextStyles.labelSm.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (hint != null) ...[
          AppWhiteSpace.hXxs,
          Text(
            hint!,
            style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
        AppWhiteSpace.hSm,
        Wrap(
          spacing: AppSpacing.snug,
          runSpacing: AppSpacing.snug,
          children: [
            for (final bucket in buckets)
              _MuscleChoice(
                key: ValueKey('${keyPrefix}_${bucket.name}'),
                label: bucket.label,
                selected: selected.contains(bucket),
                background: secondaryTone ? semantic.irisSoft : cs.primary,
                foreground: secondaryTone ? semantic.iris : cs.onPrimary,
                onTap: () => onToggle(bucket),
              ),
          ],
        ),
      ],
    );
  }
}

class _MuscleChoice extends StatelessWidget {
  const _MuscleChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? background : cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppCustomExerciseEditorTokens.muscleChipRadius,
          ),
          side: BorderSide(
            color: selected ? background : context.semanticColors.line,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected ? foreground : cs.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
