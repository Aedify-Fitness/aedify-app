import 'package:aedify/features/bodymap/application/bodymap_body_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/features/exercise_library/custom_exercise_strings.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/custom_exercise_demo_media_view.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_equipment_step.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/components/app_word_fit_text.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Uppercase section title with optional trailing text or action.
class CustomExerciseSectionHeader extends StatelessWidget {
  const CustomExerciseSectionHeader({
    super.key,
    required this.title,
    this.trailingText,
    this.actionLabel,
    this.onAction,
    this.actionKey,
  });

  final String title;
  final String? trailingText;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            title.toUpperCase(),
            style: AppTextStyles.overline.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        if (trailingText != null)
          Text(
            trailingText!,
            style: AppTextStyles.labelSm.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w400,
            ),
          ),
        if (actionLabel != null)
          TextButton(
            key: actionKey,
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: context.semanticColors.blueText,
              minimumSize: const Size(
                AppSizing.minTouchTarget,
                AppSizing.minTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              textStyle: AppTextStyles.labelMd.copyWith(
                fontSize: AppFontSizes.sm,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

/// 16:9 demo slot. Shows the picked or saved media, or a placeholder, with
/// an "Optional · stays on device" badge. Tapping opens [onTap].
class CustomExerciseDemoSlot extends StatelessWidget {
  const CustomExerciseDemoSlot({
    super.key,
    required this.media,
    required this.onTap,
  });

  final CustomExerciseDemoMedia? media;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    // Keep the placeholder clear of the badge, whose height grows with text.
    final badgeSpace =
        MediaQuery.textScalerOf(
          context,
        ).scale(AppCustomExerciseEditorTokens.demoBadgeHeight) +
        AppCustomExerciseEditorTokens.demoBadgeInset * 2;
    final showPlaceholder =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) <=
        AppFontSizes.sm * AppCustomExerciseEditorTokens.largeTextBreakpoint;
    final placeholder = !showPlaceholder
        ? const SizedBox.shrink()
        : Padding(
            padding: EdgeInsets.only(
              bottom: badgeSpace,
              top: AppCustomExerciseEditorTokens.demoBadgeInset,
              left: AppSpacing.md,
              right: AppSpacing.md,
            ),
            child: Center(
              child: Text(
                CustomExerciseStrings.demoPlaceholder,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSm.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          );
    final current = media;
    return AspectRatio(
      aspectRatio: AppCustomExerciseEditorTokens.demoAspectRatio,
      child: Material(
        color: context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(
          AppCustomExerciseEditorTokens.demoRadius,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (current == null)
              placeholder
            else
              CustomExerciseDemoMediaView(
                media: current,
                placeholder: placeholder,
              ),
            Positioned(
              left: AppCustomExerciseEditorTokens.demoBadgeInset,
              bottom: AppCustomExerciseEditorTokens.demoBadgeInset,
              right: AppCustomExerciseEditorTokens.demoBadgeInset,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Semantics(
                  button: true,
                  label: CustomExerciseStrings.demoSheetTitle,
                  hint: CustomExerciseStrings.demoBadge,
                  child: ExcludeSemantics(
                    child: Material(
                      color: cs.surfaceContainerLowest,
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey('custom_exercise_demo_slot'),
                        onTap: onTap,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppSizing.minTouchTarget,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.controlGap,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SvgPicture.asset(
                                  OutlinedSvgAssets.camera,
                                  width: AppCustomExerciseEditorTokens
                                      .demoBadgeIcon,
                                  height: AppCustomExerciseEditorTokens
                                      .demoBadgeIcon,
                                  colorFilter: ColorFilter.mode(
                                    cs.onSurface,
                                    BlendMode.srcIn,
                                  ),
                                ),
                                AppWhiteSpace.wSnug,
                                Flexible(
                                  child: Text(
                                    CustomExerciseStrings.demoBadge,
                                    style: AppTextStyles.labelSm.copyWith(
                                      color: cs.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Large name field with the Strength / Cardio / Mobility segments.
class CustomExerciseNameAndType extends StatefulWidget {
  const CustomExerciseNameAndType({
    super.key,
    required this.initialName,
    required this.onNameChanged,
    required this.modality,
    required this.onModalityChanged,
    this.errorText,
  });

  static const modalities = [
    ExerciseModality.strength,
    ExerciseModality.cardio,
    ExerciseModality.flexibility,
  ];

  final String initialName;
  final ValueChanged<String> onNameChanged;
  final ExerciseModality modality;
  final ValueChanged<ExerciseModality> onModalityChanged;
  final String? errorText;

  @override
  State<CustomExerciseNameAndType> createState() =>
      _CustomExerciseNameAndTypeState();
}

class _CustomExerciseNameAndTypeState extends State<CustomExerciseNameAndType> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(
      AppCustomExerciseEditorTokens.nameRadius,
    ),
    borderSide: BorderSide(color: color, width: width),
  );

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    const thick = AppCustomExerciseEditorTokens.nameBorder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('custom_exercise_name_field'),
          controller: _controller,
          onChanged: widget.onNameChanged,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          style: AppTextStyles.headlineMd.copyWith(color: cs.onSurface),
          decoration: InputDecoration(
            hintText: CustomExerciseStrings.nameHint,
            hintStyle: AppTextStyles.headlineMd.copyWith(
              color: cs.onSurfaceVariant,
            ),
            labelText: null,
            filled: true,
            fillColor: cs.surfaceContainerLowest,
            constraints: const BoxConstraints(
              minHeight: AppCustomExerciseEditorTokens.nameHeight,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            errorText: widget.errorText,
            enabledBorder: _border(context.semanticColors.line, thick),
            focusedBorder: _border(context.semanticColors.blueText, thick),
            errorBorder: _border(cs.error, thick),
            focusedErrorBorder: _border(cs.error, thick),
          ),
        ),
        const SizedBox(height: AppCustomExerciseEditorTokens.innerGap),
        AppSegmentedTabs(
          keyPrefix: 'custom_exercise_modality',
          labels: [
            for (final m in CustomExerciseNameAndType.modalities)
              CustomExerciseStrings.modality(m),
          ],
          selectedIndex: CustomExerciseNameAndType.modalities.indexOf(
            widget.modality,
          ),
          onSelected: (i) =>
              widget.onModalityChanged(CustomExerciseNameAndType.modalities[i]),
        ),
      ],
    );
  }
}

/// Body figure plus Primary / Secondary muscle chips. Tapping opens the
/// muscles sheet.
class CustomExerciseMusclesCard extends StatelessWidget {
  const CustomExerciseMusclesCard({
    super.key,
    required this.primary,
    required this.secondary,
    required this.onEdit,
    this.errorText,
  });

  final Set<BodymapBucket> primary;
  final Set<BodymapBucket> secondary;
  final VoidCallback onEdit;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final primaryLabels = [
      for (final b in BodymapBucket.values)
        if (primary.contains(b)) b.label,
    ];
    final secondaryLabels = [
      for (final b in BodymapBucket.values)
        if (secondary.contains(b) && !primary.contains(b)) b.label,
    ];
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: cs.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppCustomExerciseEditorTokens.cardRadius,
            ),
            side: BorderSide(color: hasError ? cs.error : semantic.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('custom_exercise_muscles_card'),
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.sm,
                right: AppSpacing.md,
                top: AppSpacing.controlGap,
                bottom: AppSpacing.controlGap,
              ),
              child: Row(
                children: [
                  Consumer(
                    builder: (context, ref, _) => BodymapFigure(
                      side: BodymapFigure.bestSide(primary, secondary),
                      body: ref.watch(BodymapBodyProvider.body),
                      primary: primary,
                      secondary: secondary,
                      width: AppCustomExerciseEditorTokens.figureWidth,
                      height: AppCustomExerciseEditorTokens.figureHeight,
                      semanticLabel: CustomExerciseStrings.bodyFigure(
                        primary: primaryLabels,
                        secondary: secondaryLabels,
                      ),
                    ),
                  ),
                  AppWhiteSpace.wRoomy,
                  Expanded(
                    child: primaryLabels.isEmpty && secondaryLabels.isEmpty
                        ? Text(
                            CustomExerciseStrings.musclesEmpty,
                            style: AppTextStyles.bodySm.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _MuscleGroup(
                                title: AppStrings.primary,
                                labels: primaryLabels,
                                background: cs.primary,
                                foreground: cs.onPrimary,
                              ),
                              if (secondaryLabels.isNotEmpty) ...[
                                AppWhiteSpace.hControlGap,
                                _MuscleGroup(
                                  title: AppStrings.secondary,
                                  labels: secondaryLabels,
                                  background: semantic.irisSoft,
                                  foreground: semantic.iris,
                                ),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) ...[
          AppWhiteSpace.hSm,
          Text(
            errorText!,
            style: AppTextStyles.bodySm.copyWith(color: cs.error),
          ),
        ],
      ],
    );
  }
}

class _MuscleGroup extends StatelessWidget {
  const _MuscleGroup({
    required this.title,
    required this.labels,
    required this.background,
    required this.foreground,
  });

  final String title;
  final List<String> labels;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.labelSm.copyWith(
            fontSize: AppFontSizes.xs,
            fontWeight: FontWeight.w600,
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        AppWhiteSpace.hSnug,
        Wrap(
          spacing: AppSpacing.snug,
          runSpacing: AppSpacing.snug,
          children: [
            for (final label in labels)
              Container(
                constraints: const BoxConstraints(
                  minHeight: AppCustomExerciseEditorTokens.muscleChipHeight,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.compact,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(
                    AppCustomExerciseEditorTokens.muscleChipRadius,
                  ),
                ),
                child: Text(
                  label,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Horizontal row of equipment tiles; one can be picked.
class CustomExerciseEquipmentTiles extends StatelessWidget {
  const CustomExerciseEquipmentTiles({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  /// Bodyweight first, then the onboarding gear catalogue.
  static final options = <(EquipmentTag, String, String)>[
    (
      EquipmentTag.bodyweight,
      CustomExerciseStrings.bodyweight,
      OutlinedSvgAssets.materialAccessibilityNew,
    ),
    ...OnboardingEquipment.grid,
  ];

  final EquipmentTag? selected;
  final ValueChanged<EquipmentTag> onSelected;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(
      context,
    ).scale(AppCustomExerciseEditorTokens.equipmentTileHeight);
    return SizedBox(
      height: scale,
      child: ListView.separated(
        key: const ValueKey('custom_exercise_equipment_list'),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: options.length,
        separatorBuilder: (_, _) => AppWhiteSpace.wSm,
        itemBuilder: (context, index) {
          final (tag, label, asset) = options[index];
          return _EquipmentTile(
            key: ValueKey('custom_exercise_equipment_${tag.name}'),
            label: label,
            asset: asset,
            selected: tag == selected,
            onTap: () => onSelected(tag),
          );
        },
      ),
    );
  }
}

class _EquipmentTile extends StatelessWidget {
  const _EquipmentTile({
    super.key,
    required this.label,
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final width = MediaQuery.textScalerOf(
      context,
    ).scale(AppCustomExerciseEditorTokens.equipmentTileWidth);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppCustomExerciseEditorTokens.tileRadius,
          ),
          side: BorderSide(
            color: selected ? semantic.blueText : semantic.line,
            width: selected ? AppCustomExerciseEditorTokens.selectedBorder : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    asset,
                    width: AppCustomExerciseEditorTokens.equipmentIcon,
                    height: AppCustomExerciseEditorTokens.equipmentIcon,
                    colorFilter: ColorFilter.mode(
                      selected ? semantic.blueText : cs.onSurfaceVariant,
                      BlendMode.srcIn,
                    ),
                  ),
                  AppWhiteSpace.hSnug,
                  AppWordFitText(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSm.copyWith(
                      fontSize: AppFontSizes.xs,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "How you log it" cards, Compound / Isolation and the One side switch.
class CustomExerciseLoggingSection extends StatelessWidget {
  const CustomExerciseLoggingSection({
    super.key,
    required this.loggingType,
    required this.onLoggingTypeChanged,
    required this.mechanic,
    required this.onMechanicChanged,
    required this.isUnilateral,
    required this.onUnilateralChanged,
    required this.usesMetricUnits,
  });

  final ExerciseLoggingType? loggingType;
  final ValueChanged<ExerciseLoggingType> onLoggingTypeChanged;
  final ExerciseMechanic? mechanic;
  final ValueChanged<ExerciseMechanic> onMechanicChanged;
  final bool isUnilateral;
  final ValueChanged<bool> onUnilateralChanged;
  final bool usesMetricUnits;

  bool _largeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
      AppFontSizes.sm * AppCustomExerciseEditorTokens.largeTextBreakpoint;

  @override
  Widget build(BuildContext context) {
    final large = _largeText(context);
    final cards = [
      for (final type in ExerciseLoggingType.values)
        _LoggingCard(
          key: ValueKey('custom_exercise_logging_${type.name}'),
          title: CustomExerciseStrings.loggingTitle(type),
          example: CustomExerciseStrings.loggingExample(
            type,
            metric: usesMetricUnits,
          ),
          selected: type == loggingType,
          onTap: () => onLoggingTypeChanged(type),
        ),
    ];
    final mechanicTabs = AppSegmentedTabs(
      keyPrefix: 'custom_exercise_mechanic',
      labels: [
        for (final m in ExerciseMechanic.values)
          CustomExerciseStrings.mechanic(m),
      ],
      selectedIndex: mechanic == null
          ? -1
          : ExerciseMechanic.values.indexOf(mechanic!),
      onSelected: (i) => onMechanicChanged(ExerciseMechanic.values[i]),
    );
    final side = _OneSideSwitch(
      value: isUnilateral,
      onChanged: onUnilateralChanged,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (large)
          for (final (i, card) in cards.indexed) ...[
            if (i > 0) AppWhiteSpace.hSm,
            card,
          ]
        else
          for (var row = 0; row < cards.length; row += 2) ...[
            if (row > 0) AppWhiteSpace.hSm,
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[row]),
                  AppWhiteSpace.wSm,
                  Expanded(
                    child: row + 1 < cards.length
                        ? cards[row + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        AppWhiteSpace.hSm,
        if (large) ...[
          mechanicTabs,
          AppWhiteSpace.hSm,
          side,
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: mechanicTabs),
                AppWhiteSpace.wSm,
                Expanded(child: side),
              ],
            ),
          ),
      ],
    );
  }
}

class _LoggingCard extends StatelessWidget {
  const _LoggingCard({
    super.key,
    required this.title,
    required this.example,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String example;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppCustomExerciseEditorTokens.tileRadius,
          ),
          side: BorderSide(
            color: selected ? semantic.blueText : semantic.line,
            width: selected ? AppCustomExerciseEditorTokens.selectedBorder : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.roomy,
              vertical: AppSpacing.controlGap,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                AppWhiteSpace.hXs,
                Text(
                  example,
                  style: AppTextStyles.titleMd.copyWith(
                    fontSize: AppFontSizes.lg,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OneSideSwitch extends StatelessWidget {
  const _OneSideSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      label: CustomExerciseStrings.unilateral,
      child: Material(
        color: context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(
          AppCustomExerciseEditorTokens.segmentRadius,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.controlGap),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      CustomExerciseStrings.oneSide,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.sm,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  Switch(
                    key: const ValueKey('custom_exercise_one_side'),
                    value: value,
                    onChanged: onChanged,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Numbered step cards with an "Add step" button.
class CustomExerciseStepCards extends StatefulWidget {
  const CustomExerciseStepCards({
    super.key,
    required this.steps,
    required this.onAdd,
    required this.onChanged,
    required this.onRemove,
    this.errorIndexes = const {},
  });

  final List<String> steps;
  final VoidCallback onAdd;
  final void Function(int index, String value) onChanged;
  final ValueChanged<int> onRemove;
  final Set<int> errorIndexes;

  @override
  State<CustomExerciseStepCards> createState() =>
      _CustomExerciseStepCardsState();
}

class _CustomExerciseStepCardsState extends State<CustomExerciseStepCards> {
  final List<TextEditingController> _controllers = [];
  final List<FocusNode> _focus = [];

  /// The step the user just removed; its controller goes once the parent
  /// list shrinks, so the others keep their text and focus.
  int? _removedIndex;

  @override
  void initState() {
    super.initState();
    for (final step in widget.steps) {
      _controllers.add(TextEditingController(text: step));
      _focus.add(FocusNode());
    }
  }

  @override
  void didUpdateWidget(CustomExerciseStepCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    final added = widget.steps.length > _controllers.length;
    while (_controllers.length < widget.steps.length) {
      _controllers.add(
        TextEditingController(text: widget.steps[_controllers.length]),
      );
      _focus.add(FocusNode());
    }
    while (_controllers.length > widget.steps.length) {
      final removed = _removedIndex;
      final index = removed != null && removed < _controllers.length
          ? removed
          : _controllers.length - 1;
      _controllers.removeAt(index).dispose();
      _focus.removeAt(index).dispose();
      _removedIndex = null;
    }
    for (var i = 0; i < widget.steps.length; i++) {
      if (_controllers[i].text != widget.steps[i]) {
        _controllers[i].text = widget.steps[i];
      }
    }
    if (added) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _focus.isNotEmpty) _focus.last.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  void _remove(int index) {
    _removedIndex = index;
    widget.onRemove(index);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.steps.length; i++) ...[
          Container(
            key: ValueKey('custom_exercise_step_$i'),
            padding: const EdgeInsets.only(
              left: AppSpacing.roomy,
              top: AppSpacing.controlGap,
              bottom: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(
                AppCustomExerciseEditorTokens.tileRadius,
              ),
              border: Border.all(
                color: widget.errorIndexes.contains(i)
                    ? cs.error
                    : semantic.line,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppCustomExerciseEditorTokens.stepBadge,
                  height: AppCustomExerciseEditorTokens.stepBadge,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: semantic.surface2,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                AppWhiteSpace.wControlGap,
                Expanded(
                  child: TextField(
                    key: ValueKey('custom_exercise_step_field_$i'),
                    controller: _controllers[i],
                    focusNode: _focus[i],
                    onChanged: (value) => widget.onChanged(i, value),
                    minLines: 1,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxs,
                      ),
                      hintText: CustomExerciseStrings.stepHint,
                      semanticCounterText: CustomExerciseStrings.step(i + 1),
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey('custom_exercise_step_remove_$i'),
                  tooltip: CustomExerciseStrings.removeStep,
                  onPressed: () => _remove(i),
                  icon: SvgPicture.asset(
                    OutlinedSvgAssets.xMark,
                    width: AppSizing.iconSm,
                    height: AppSizing.iconSm,
                    colorFilter: ColorFilter.mode(
                      cs.onSurfaceVariant,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ],
            ),
          ),
          AppWhiteSpace.hSm,
        ],
        OutlinedButton(
          key: const ValueKey('custom_exercise_add_step'),
          onPressed: widget.onAdd,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(
              AppCustomExerciseEditorTokens.addStepHeight,
            ),
            foregroundColor: cs.onSurface,
            side: BorderSide(color: semantic.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                AppCustomExerciseEditorTokens.tileRadius,
              ),
            ),
            textStyle: AppTextStyles.labelMd.copyWith(
              fontSize: AppFontSizes.sm,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text(CustomExerciseStrings.addStep),
        ),
      ],
    );
  }
}

/// How the exercise will look as a library row.
class CustomExerciseLibraryPreview extends StatelessWidget {
  const CustomExerciseLibraryPreview({
    super.key,
    required this.name,
    required this.meta,
    this.media,
  });

  final String name;
  final String meta;
  final CustomExerciseDemoMedia? media;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final current = media;
    final thumbBackground = ColoredBox(color: semantic.surface2);
    final largeText =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
        AppFontSizes.sm * AppCustomExerciseEditorTokens.largeTextBreakpoint;
    final tag = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: semantic.irisSoft,
        borderRadius: BorderRadius.circular(
          AppCustomExerciseEditorTokens.tagRadius,
        ),
      ),
      child: Text(
        CustomExerciseStrings.custom,
        style: AppTextStyles.labelSm.copyWith(
          fontSize: AppFontSizes.xs,
          fontWeight: FontWeight.w600,
          color: semantic.iris,
        ),
      ),
    );
    return Container(
      key: const ValueKey('custom_exercise_library_preview'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.roomy,
        vertical: AppSpacing.controlGap,
      ),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(
          AppCustomExerciseEditorTokens.previewRadius,
        ),
        border: Border.all(color: semantic.line),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(
              AppCustomExerciseEditorTokens.previewThumbRadius,
            ),
            child: SizedBox.square(
              dimension: AppCustomExerciseEditorTokens.previewThumb,
              child: current != null && current.type == DemoMediaType.photo
                  ? ExcludeSemantics(
                      child: CustomExerciseDemoMediaView(
                        media: current,
                        placeholder: thumbBackground,
                      ),
                    )
                  : thumbBackground,
            ),
          ),
          AppWhiteSpace.wControlGap,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppWordFitText(
                  name,
                  style: AppTextStyles.labelMd.copyWith(
                    fontSize: AppFontSizes.body,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                if (meta.isNotEmpty) ...[
                  AppWhiteSpace.hXxs,
                  AppWordFitText(
                    meta,
                    style: AppTextStyles.bodySm.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
                if (largeText) ...[AppWhiteSpace.hSnug, tag],
              ],
            ),
          ),
          if (!largeText) ...[AppWhiteSpace.wControlGap, tag],
        ],
      ),
    );
  }
}
