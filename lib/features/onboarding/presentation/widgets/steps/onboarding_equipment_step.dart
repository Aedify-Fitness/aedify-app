import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// A quick-setup preset on the equipment step.
enum OnboardingEquipmentSetup {
  fullGym(
    OnboardingStrings.fullGym,
    OnboardingStrings.fullGymHint,
    OutlinedSvgAssets.setupFullGym,
  ),
  homeGym(
    OnboardingStrings.homeGym,
    OnboardingStrings.homeGymHint,
    OutlinedSvgAssets.setupHomeGym,
  ),
  minimal(
    OnboardingStrings.minimal,
    OnboardingStrings.minimalHint,
    OutlinedSvgAssets.setupMinimal,
  );

  const OnboardingEquipmentSetup(this.label, this.hint, this.icon);

  final String label;
  final String hint;
  final String icon;

  /// The grid items this setup selects.
  Set<EquipmentTag> get gear => switch (this) {
    OnboardingEquipmentSetup.fullGym => OnboardingEquipment.gridTags.toSet(),
    OnboardingEquipmentSetup.homeGym => const {
      EquipmentTag.barbell,
      EquipmentTag.dumbbell,
      EquipmentTag.bench,
      EquipmentTag.squatRack,
      EquipmentTag.pullUpBar,
      EquipmentTag.cable,
      EquipmentTag.kettlebell,
    },
    OnboardingEquipmentSetup.minimal => const {
      EquipmentTag.bands,
      EquipmentTag.kettlebell,
    },
  };
}

/// Equipment grid catalogue and selection rules.
///
/// Bodyweight is always available, so it is kept in the saved set whenever
/// the user edits equipment here; it is not a tile. Tags that have no tile
/// (e.g. from an older draft) are preserved untouched.
class OnboardingEquipment {
  OnboardingEquipment._();

  static const grid = [
    (
      EquipmentTag.barbell,
      OnboardingStrings.barbell,
      OutlinedSvgAssets.gearBarbell,
    ),
    (
      EquipmentTag.dumbbell,
      OnboardingStrings.dumbbells,
      OutlinedSvgAssets.gearDumbbells,
    ),
    (EquipmentTag.bench, OnboardingStrings.bench, OutlinedSvgAssets.gearBench),
    (
      EquipmentTag.squatRack,
      OnboardingStrings.squatRack,
      OutlinedSvgAssets.gearSquatRack,
    ),
    (
      EquipmentTag.pullUpBar,
      OnboardingStrings.pullUpBar,
      OutlinedSvgAssets.gearPullUpBar,
    ),
    (EquipmentTag.cable, OnboardingStrings.cable, OutlinedSvgAssets.gearCable),
    (
      EquipmentTag.machine,
      OnboardingStrings.machines,
      OutlinedSvgAssets.gearMachines,
    ),
    (
      EquipmentTag.smithMachine,
      OnboardingStrings.smith,
      OutlinedSvgAssets.gearSmith,
    ),
    (EquipmentTag.ezBar, OnboardingStrings.ezBar, OutlinedSvgAssets.gearEzBar),
    (
      EquipmentTag.kettlebell,
      OnboardingStrings.kettlebell,
      OutlinedSvgAssets.gearKettlebell,
    ),
    (EquipmentTag.bands, OnboardingStrings.bands, OutlinedSvgAssets.gearBands),
    (
      EquipmentTag.medicineBall,
      OnboardingStrings.medBall,
      OutlinedSvgAssets.gearMedBall,
    ),
    (
      EquipmentTag.cardioMachine,
      OnboardingStrings.cardio,
      OutlinedSvgAssets.gearCardio,
    ),
    (EquipmentTag.trx, OnboardingStrings.trx, OutlinedSvgAssets.gearTrx),
    (EquipmentTag.bosuBall, OnboardingStrings.bosu, OutlinedSvgAssets.gearBosu),
  ];

  static final gridTags = [for (final item in grid) item.$1];

  /// Selected tiles in [equipment].
  static Set<EquipmentTag> selectedGear(Set<EquipmentTag> equipment) =>
      equipment.where(gridTags.contains).toSet();

  /// The setup whose gear exactly matches the selected tiles, if any.
  static OnboardingEquipmentSetup? matchingSetup(Set<EquipmentTag> equipment) {
    final gear = selectedGear(equipment);
    for (final setup in OnboardingEquipmentSetup.values) {
      final preset = setup.gear;
      if (preset.length == gear.length && preset.containsAll(gear)) {
        return setup;
      }
    }
    return null;
  }

  /// [equipment] with its tiles replaced by [gear], plus bodyweight.
  static Set<EquipmentTag> withGear(
    Set<EquipmentTag> equipment,
    Set<EquipmentTag> gear,
  ) => {
    ...equipment.where((tag) => !gridTags.contains(tag)),
    ...gear,
    EquipmentTag.bodyweight,
  };

  /// Footer caption: the matching setup, "Custom setup" or "Bodyweight only".
  static String summary(Set<EquipmentTag> equipment) {
    final setup = matchingSetup(equipment);
    if (setup != null) return setup.label;
    return selectedGear(equipment).isEmpty
        ? OnboardingStrings.noEquipment
        : OnboardingStrings.customSetup;
  }
}

/// Step 5 · Equipment: quick setups plus a fine-tune grid.
class OnboardingEquipmentStep extends StatelessWidget {
  const OnboardingEquipmentStep({
    super.key,
    required this.draft,
    required this.onUpdateDraft,
  });

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;

  @override
  Widget build(BuildContext context) {
    final equipment = draft.equipmentAccess;
    final gear = OnboardingEquipment.selectedGear(equipment);
    final setup = OnboardingEquipment.matchingSetup(equipment);
    final large = OnboardingLayout.largeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const OnboardingEyebrow(OnboardingStrings.quickSetups),
        AppWhiteSpace.hCompact,
        _Columns(
          columns: large ? 1 : OnboardingEquipmentSetup.values.length,
          children: [
            for (final option in OnboardingEquipmentSetup.values)
              _SetupCard(
                key: ValueKey<String>('onboarding_setup_${option.name}'),
                setup: option,
                selected: setup == option,
                onTap: () => _apply(option.gear),
              ),
          ],
        ),
        const SizedBox(height: AppOnboardingTokens.sectionGap),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          children: [
            const OnboardingEyebrow(OnboardingStrings.yourEquipment),
            Text(
              OnboardingStrings.equipmentCount(
                gear.length,
                OnboardingEquipment.grid.length,
              ),
              key: const ValueKey<String>('onboarding_equipment_count'),
              style: AppTextStyles.labelSm.copyWith(
                fontFamily: AppTextStyles.interTight,
                fontWeight: FontWeight.w600,
                color: context.semanticColors.blueText,
              ),
            ),
          ],
        ),
        AppWhiteSpace.hCompact,
        _Columns(
          columns: large ? 1 : 3,
          children: [
            for (final (tag, label, icon) in OnboardingEquipment.grid)
              _GearTile(
                key: ValueKey<String>('onboarding_gear_${tag.name}'),
                label: label,
                icon: icon,
                selected: gear.contains(tag),
                onTap: () {
                  final updated = Set<EquipmentTag>.of(gear);
                  if (!updated.remove(tag)) updated.add(tag);
                  _apply(updated);
                },
              ),
          ],
        ),
        const SizedBox(height: AppOnboardingTokens.sectionGap),
        const _EquipmentNote(),
      ],
    );
  }

  void _apply(Set<EquipmentTag> gear) {
    onUpdateDraft(
      draft.copyWith(
        equipmentAccess: OnboardingEquipment.withGear(
          draft.equipmentAccess,
          gear,
        ),
      ),
    );
  }
}

/// Sticky footer for the equipment step: selection count, setup name and
/// the Continue button.
class OnboardingEquipmentFooter extends StatelessWidget {
  const OnboardingEquipmentFooter({
    super.key,
    required this.equipment,
    required this.button,
  });

  final Set<EquipmentTag> equipment;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final count = OnboardingEquipment.selectedGear(equipment).length;
    final summary = Column(
      key: const ValueKey<String>('onboarding_equipment_summary'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          OnboardingStrings.selectedCount(count),
          style: AppTextStyles.titleMd.copyWith(
            fontFamily: AppTextStyles.interTight,
            color: context.colorScheme.onSurface,
          ),
        ),
        AppWhiteSpace.hXxs,
        Text(
          OnboardingEquipment.summary(equipment),
          style: AppTextStyles.labelXs.copyWith(
            fontWeight: FontWeight.w400,
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    if (OnboardingLayout.largeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [summary, AppWhiteSpace.hControlGap, button],
      );
    }
    return Row(
      children: [
        summary,
        AppWhiteSpace.wRoomy,
        Expanded(child: button),
      ],
    );
  }
}

/// Equal-width columns that grow to fit their content (rows wrap).
class _Columns extends StatelessWidget {
  const _Columns({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = AppSpacing.sm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var start = 0; start < children.length; start += columns) ...[
          if (start > 0) const SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = start; i < start + columns; i++) ...[
                  if (i > start) const SizedBox(width: gap),
                  Expanded(
                    child: i < children.length
                        ? children[i]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SetupCard extends StatelessWidget {
  const _SetupCard({
    super.key,
    required this.setup,
    required this.selected,
    required this.onTap,
  });

  final OnboardingEquipmentSetup setup;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final fg = selected ? scheme.surface : scheme.onSurface;
    return Semantics(
      button: true,
      toggled: selected,
      child: Material(
        color: selected ? scheme.onSurface : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppOnboardingTokens.presetRadius),
          side: selected
              ? BorderSide.none
              : BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppOnboardingTokens.presetPadding,
              vertical: AppSpacing.roomy,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SvgPicture.asset(
                  setup.icon,
                  width: AppOnboardingTokens.optionGlyph,
                  height: AppOnboardingTokens.optionGlyph,
                  colorFilter: ColorFilter.mode(fg, BlendMode.srcIn),
                ),
                AppWhiteSpace.hCompact,
                Text(
                  setup.label,
                  style: AppTextStyles.labelMd.copyWith(
                    fontSize: AppFontSizes.sm,
                    color: fg,
                  ),
                ),
                AppWhiteSpace.hXxs,
                Text(
                  setup.hint,
                  style: AppTextStyles.labelXs.copyWith(
                    fontWeight: FontWeight.w400,
                    color: fg.withValues(alpha: _hintOpacity),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _hintOpacity = 0.8;
}

class _GearTile extends StatelessWidget {
  const _GearTile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = context.semanticColors;
    return Semantics(
      button: true,
      toggled: selected,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppOnboardingTokens.presetRadius),
          side: selected
              ? BorderSide(
                  color: colors.blueText,
                  width: AppOnboardingTokens.selectedBorder,
                )
              : BorderSide(color: colors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppOnboardingTokens.gearTileHeight,
            ),
            child: Stack(
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.snug,
                      vertical: AppSpacing.compact,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OnboardingIconWell(
                          icon: icon,
                          size: AppOnboardingTokens.gearIcon,
                          radius: AppOnboardingTokens.gearIconRadius,
                          background: selected
                              ? scheme.primary
                              : colors.surface2,
                          foreground: selected
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant,
                        ),
                        AppWhiteSpace.hSm,
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.labelSm.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (selected)
                  const Positioned(
                    top: AppOnboardingTokens.gearBadgeInset,
                    right: AppOnboardingTokens.gearBadgeInset,
                    child: OnboardingCheckDot(
                      selected: true,
                      size: AppOnboardingTokens.gearBadge,
                      glyph: AppOnboardingTokens.gearBadgeGlyph,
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

class _EquipmentNote extends StatelessWidget {
  const _EquipmentNote();

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.roomy),
      decoration: BoxDecoration(
        color: colors.irisSoft,
        borderRadius: BorderRadius.circular(AppOnboardingTokens.noteRadius),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            OutlinedSvgAssets.infoNote,
            width: AppOnboardingTokens.noteIcon,
            height: AppOnboardingTokens.noteIcon,
            colorFilter: ColorFilter.mode(colors.iris, BlendMode.srcIn),
          ),
          AppWhiteSpace.wControlGap,
          Expanded(
            child: Text(
              OnboardingStrings.equipmentNote,
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w400,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
