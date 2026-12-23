import 'package:aedify/features/exercise_library/application/exercise_browse_providers.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_sheet_actions.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Counts the exercises a filter would show, for "Show N exercises".
typedef ExerciseFilterCounter = Future<int> Function(ExerciseFilterState);

/// "Filter exercises" sheet (design `ShFilters`): equipment, mechanic, level
/// and show switches, each multi-select. Returns the chosen filter on
/// "Show N exercises"; closing changes nothing. The search text and quick
/// chip in [initial] are kept as they are.
class ExerciseFiltersSheet extends ConsumerStatefulWidget {
  const ExerciseFiltersSheet({
    super.key,
    required this.initial,
    required this.count,
  });

  final ExerciseFilterState initial;
  final ExerciseFilterCounter count;

  static Future<ExerciseFilterState?> show(
    BuildContext context, {
    required ExerciseFilterState initial,
    required ExerciseFilterCounter count,
  }) => AppSheetPanel.show<ExerciseFilterState>(
    context,
    ExerciseFiltersSheet(initial: initial, count: count),
  );

  @override
  ConsumerState<ExerciseFiltersSheet> createState() =>
      _ExerciseFiltersSheetState();
}

class _ExerciseFiltersSheetState extends ConsumerState<ExerciseFiltersSheet> {
  late ExerciseFilterState _draft = widget.initial;
  late bool _moreEquipment = widget.initial.equipment.any(
    (tag) => !ExerciseFilterStrings.primaryEquipment.contains(tag),
  );
  int? _count;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _recount();
  }

  void _update(ExerciseFilterState next) {
    setState(() => _draft = next);
    _recount();
  }

  /// Counts for the latest draft only; slower earlier answers are dropped.
  Future<void> _recount() async {
    final request = ++_request;
    try {
      final count = await widget.count(_draft);
      if (mounted && request == _request) setState(() => _count = count);
    } catch (_) {
      if (mounted && request == _request) setState(() => _count = null);
    }
  }

  List<EquipmentTag> _equipment(Set<EquipmentTag> available) {
    const primary = ExerciseFilterStrings.primaryEquipment;
    if (!_moreEquipment) return primary;
    final extra =
        available
            .where((tag) => !primary.contains(tag))
            .followedBy(_draft.equipment.where((t) => !primary.contains(t)))
            .toSet()
            .toList()
          ..sort(
            (a, b) => ExerciseFilterStrings.equipment(
              a,
            ).compareTo(ExerciseFilterStrings.equipment(b)),
          );
    return [...primary, ...extra];
  }

  @override
  Widget build(BuildContext context) {
    final available =
        ref
            .watch(ExerciseBrowseProviders.availableEquipmentProvider)
            .asData
            ?.value ??
        const <EquipmentTag>{};
    final hasMore = available.any(
      (tag) => !ExerciseFilterStrings.primaryEquipment.contains(tag),
    );
    final count = _count;
    return AppSheetPanel(
      key: const ValueKey('exercise_filters_sheet'),
      title: ExerciseFilterStrings.title,
      children: [
        _Group(
          title: ExerciseFilterStrings.equipmentTitle,
          children: [
            for (final tag in _equipment(available))
              _Choice(
                key: ValueKey('exercise_filter_equipment_${tag.name}'),
                label: ExerciseFilterStrings.equipment(tag),
                selected: _draft.equipment.contains(tag),
                onTap: () => _update(
                  _draft.copyWith(
                    equipment: ExerciseFilterState.toggle(
                      _draft.equipment,
                      tag,
                    ),
                  ),
                ),
              ),
            if (hasMore)
              _MoreChip(
                key: const ValueKey('exercise_filter_equipment_more'),
                label: _moreEquipment
                    ? ExerciseFilterStrings.showFewer
                    : ExerciseFilterStrings.showMore,
                onTap: () => setState(() => _moreEquipment = !_moreEquipment),
              ),
          ],
        ),
        _Group(
          title: ExerciseFilterStrings.mechanic,
          children: [
            for (final mechanic in ExerciseMechanic.values)
              _Choice(
                key: ValueKey('exercise_filter_mechanic_${mechanic.name}'),
                label: ExerciseFilterStrings.mechanicLabel(mechanic),
                selected: _draft.mechanics.contains(mechanic),
                onTap: () => _update(
                  _draft.copyWith(
                    mechanics: ExerciseFilterState.toggle(
                      _draft.mechanics,
                      mechanic,
                    ),
                  ),
                ),
              ),
          ],
        ),
        _Group(
          title: ExerciseFilterStrings.level,
          children: [
            for (final level in ExerciseDifficulty.values)
              _Choice(
                key: ValueKey('exercise_filter_level_${level.name}'),
                label: ExerciseFilterStrings.difficulty(level),
                selected: _draft.difficulties.contains(level),
                onTap: () => _update(
                  _draft.copyWith(
                    difficulties: ExerciseFilterState.toggle(
                      _draft.difficulties,
                      level,
                    ),
                  ),
                ),
              ),
          ],
        ),
        _Group(
          title: ExerciseFilterStrings.show,
          children: [
            _Choice(
              key: const ValueKey('exercise_filter_favourites'),
              label: ExerciseFilterStrings.favouritesOnly,
              selected: _draft.favoritesOnly,
              onTap: () => _update(
                _draft.copyWith(favoritesOnly: !_draft.favoritesOnly),
              ),
            ),
            _Choice(
              key: const ValueKey('exercise_filter_hide_avoided'),
              label: ExerciseFilterStrings.hideAvoided,
              selected: _draft.excludeSubstituted,
              onTap: () => _update(
                _draft.copyWith(excludeSubstituted: !_draft.excludeSubstituted),
              ),
            ),
            _Choice(
              key: const ValueKey('exercise_filter_custom'),
              label: ExerciseFilterStrings.customOnly,
              selected: _draft.customOnly,
              onTap: () =>
                  _update(_draft.copyWith(customOnly: !_draft.customOnly)),
            ),
          ],
        ),
        ExerciseSheetActions(
          secondary: FilledButton(
            key: const ValueKey('exercise_filter_reset'),
            style: AppPillButtons.secondary(context).copyWith(
              minimumSize: const WidgetStatePropertyAll(
                Size(
                  AppSizing.minTouchTarget,
                  AppStatsTokens.primaryButtonHeight,
                ),
              ),
            ),
            onPressed: _draft.hasSheetFilters
                ? () => _update(_draft.withoutSheetFilters())
                : null,
            child: const Text(ExerciseFilterStrings.reset),
          ),
          primary: FilledButton(
            key: const ValueKey('exercise_filter_apply'),
            style: AppPillButtons.primary(context),
            onPressed: () => context.pop(_draft),
            child: Text(
              count == null
                  ? ExerciseFilterStrings.counting
                  : ExerciseFilterStrings.showCount(count),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: AppTextStyles.labelMd.copyWith(
            fontSize: AppFontSizes.sm,
            color: context.colorScheme.onSurface,
          ),
        ),
      ),
      AppWhiteSpace.hSm,
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: children,
      ),
    ],
  );
}

/// Stadium chip: filled when on, outlined when off.
class _Choice extends StatelessWidget {
  const _Choice({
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
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: selected ? cs.primary : Colors.transparent,
        shape: StadiumBorder(
          side: selected
              ? BorderSide.none
              : BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppLibraryTokens.chipHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLibraryTokens.chipHorizontal,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                label,
                style: AppTextStyles.labelMd.copyWith(
                  fontSize: AppFontSizes.sm,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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

/// "Show more" / "Show fewer" for the equipment list.
class _MoreChip extends StatelessWidget {
  const _MoreChip({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.semanticColors.surface2,
    shape: const StadiumBorder(),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppLibraryTokens.chipHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppLibraryTokens.chipHorizontal,
            vertical: AppSpacing.xs,
          ),
          child: Text(
            label,
            style: AppTextStyles.labelMd.copyWith(
              fontSize: AppFontSizes.sm,
              color: context.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    ),
  );
}
