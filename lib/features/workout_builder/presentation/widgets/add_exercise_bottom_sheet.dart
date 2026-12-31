import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/application/exercise_browse_providers.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/features/exercise_library/presentation/library_strings.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_filter_button.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_filters_sheet.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_search_empty_state.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/library_exercise_row.dart';
import 'package:aedify/features/workout_builder/domain/exercise_reference.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_sheet_actions.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_durations.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// "Add exercises" picker (design `ShAddExercise`). It keeps its own search
/// and filters, so nothing typed or chosen here changes the Library page.
class AddExerciseBottomSheet extends ConsumerStatefulWidget {
  const AddExerciseBottomSheet({
    super.key,
    required this.onSelectExercises,
    this.initialSelections = const <ExerciseReference>[],
    this.excludedExerciseIds = const <int>[],
  });

  final ValueChanged<List<ExerciseReference>> onSelectExercises;
  final Iterable<ExerciseReference> initialSelections;
  final Iterable<int> excludedExerciseIds;

  @override
  ConsumerState<AddExerciseBottomSheet> createState() =>
      _AddExerciseBottomSheetState();
}

/// Quick chips above the list.
enum _Quick { all, recent, favourites, muscle }

class _Chip {
  const _Chip(this.label, this.quick, [this.bucket]);
  final String label;
  final _Quick quick;
  final BodymapBucket? bucket;
}

class _AddExerciseBottomSheetState
    extends ConsumerState<AddExerciseBottomSheet> {
  final _searchController = TextEditingController();
  late final Map<int, ExerciseReference> _selectedById;
  late final Set<int> _excludedIds;

  /// Recent and Favourites narrow the list here rather than through the
  /// shared filter, so the Filters sheet's switches stay independent.
  _Quick _quick = _Quick.all;
  bool _creating = false;

  static const _chips = [
    _Chip(AppStrings.filterAll, _Quick.all),
    _Chip(ExerciseFilterStrings.recent, _Quick.recent),
    _Chip(ExerciseFilterStrings.favourites, _Quick.favourites),
    _Chip(AppStrings.filterChest, _Quick.muscle, BodymapBucket.chest),
    _Chip(AppStrings.filterBack, _Quick.muscle, BodymapBucket.back),
    _Chip(AppStrings.filterLegs, _Quick.muscle, BodymapBucket.quads),
    _Chip(AppStrings.filterShoulders, _Quick.muscle, BodymapBucket.shoulders),
    _Chip(AppStrings.filterArms, _Quick.muscle, BodymapBucket.biceps),
    _Chip(AppStrings.filterCore, _Quick.muscle, BodymapBucket.core),
  ];

  static final _provider = AppProviders.exercisePickerSearchControllerProvider;

  @override
  void initState() {
    super.initState();
    _excludedIds = widget.excludedExerciseIds.toSet();
    _selectedById = {
      for (final exercise in widget.initialSelections)
        if (!_excludedIds.contains(exercise.exerciseId))
          exercise.exerciseId: exercise,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _recent => _quick == _Quick.recent;

  bool _isOn(_Chip chip, ExerciseFilterState filters) => switch (chip.quick) {
    _Quick.muscle =>
      _quick == _Quick.muscle && filters.muscleGroup == chip.bucket,
    _ => _quick == chip.quick,
  };

  void _select(_Chip chip, ExerciseFilterState filters) {
    setState(() => _quick = chip.quick);
    if (filters.muscleGroup == chip.bucket) return;
    ref
        .read(_provider.notifier)
        .updateFilters(
          filters.copyWith(
            muscleGroup: chip.bucket,
            clearMuscleGroup: chip.bucket == null,
          ),
        );
  }

  /// The rows to show: not excluded and, for Recent, done in the last 30
  /// days, most recent first.
  List<ExerciseListItem> _visible(
    List<ExerciseListItem> items,
    List<int>? recentIds,
  ) {
    final available = items.where(
      (item) =>
          !_excludedIds.contains(item.id) &&
          (_quick != _Quick.favourites || item.isFavorite),
    );
    if (!_recent) return available.toList(growable: false);
    final order = {
      for (final (index, id) in (recentIds ?? const <int>[]).indexed) id: index,
    };
    return available.where((item) => order.containsKey(item.id)).toList()
      ..sort((a, b) => order[a.id]!.compareTo(order[b.id]!));
  }

  Future<int> _count(ExerciseFilterState filters) async {
    final items = await ref
        .read(AppProviders.exerciseRepositoryProvider)
        .searchExercises(filters);
    final recentIds = _recent
        ? await ref.read(
            ExerciseBrowseProviders.recentExerciseIdsProvider.future,
          )
        : null;
    return _visible(items, recentIds).length;
  }

  Future<void> _openFilters() async {
    final notifier = ref.read(_provider.notifier);
    final chosen = await ExerciseFiltersSheet.show(
      context,
      initial: ref.read(_provider).filters,
      count: _count,
    );
    if (chosen != null && mounted) await notifier.updateFilters(chosen);
  }

  void _toggle(ExerciseListItem item) => setState(() {
    if (_selectedById.remove(item.id) == null) {
      _selectedById[item.id] = ExerciseReference(
        exerciseId: item.id,
        name: item.name,
        modality: item.modality.dbValue,
        loggingType: item.loggingType.dbValue,
        equipment: item.equipment?.dbValue,
        isCustom: item.isCustom,
      );
    }
  });

  Future<void> _createExercise() async {
    if (_creating) return;
    setState(() => _creating = true);
    final name = _searchController.text;
    try {
      final created = await context.pushNamed<bool>(
        AppRoutes.customExerciseCreate().name,
        queryParameters: {
          if (name.trim().isNotEmpty)
            AppRoutes.customExerciseNameParameter:
                ExerciseFilterStrings.nameFromQuery(name),
        },
      );
      if (created == true && mounted) {
        await ref.read(_provider.notifier).reload();
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _clearFilters() {
    setState(() => _quick = _Quick.all);
    ref.read(_provider.notifier).clearFiltersKeepingSearch();
  }

  void _confirm() {
    widget.onSelectExercises(_selectedById.values.toList(growable: false));
    context.pop();
  }

  /// False until the exercise library is on the device (first download still
  /// running, failed or offline).
  bool get _hasLibrary =>
      ref
          .watch(AppProviders.exerciseDatasetSyncControllerProvider)
          .asData
          ?.value
          .hasLibrary ??
      true;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final search = ref.watch(_provider);
    final notifier = ref.read(_provider.notifier);
    final recent = _recent
        ? ref.watch(ExerciseBrowseProviders.recentExerciseIdsProvider)
        : null;
    final loading = search.isLoading || (recent?.isLoading ?? false);
    final items = _visible(search.items, recent?.asData?.value);
    final filters = search.filters;
    final chip = _chips.firstWhere((chip) => _isOn(chip, filters));
    final count = _selectedById.length;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    Widget body;
    if (loading) {
      body = const Center(
        child: CircularProgressIndicator(semanticsLabel: AppStrings.loading),
      );
    } else if (search.errorCode != null || (recent?.hasError ?? false)) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppStrings.searchFailed,
              style: AppTextStyles.bodyMd.copyWith(color: cs.error),
            ),
            AppWhiteSpace.hSm,
            TextButton(
              onPressed: () {
                ref.invalidate(
                  ExerciseBrowseProviders.recentExerciseIdsProvider,
                );
                notifier.reload();
              },
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      );
    } else if (items.isEmpty && !_hasLibrary) {
      body = const _LibraryLoading();
    } else if (items.isEmpty) {
      final noRecent = _recent && filters.searchQuery.trim().isEmpty;
      body = SingleChildScrollView(
        child: ExerciseSearchEmptyState(
          query: filters.searchQuery,
          activeFilters: ExerciseFilterStrings.activeLabels(
            filters,
            chip: chip.quick == _Quick.all ? null : chip.label,
          ),
          emptyMessage: noRecent ? ExerciseFilterStrings.noRecent : null,
          onCreate: _creating ? null : _createExercise,
          onClearFilters: _quick != _Quick.all || filters.hasSheetFilters
              ? _clearFilters
              : null,
        ),
      );
    } else {
      body = ListView.builder(
        key: const ValueKey('add_exercise_list'),
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return _PickerRow(
            key: ValueKey('add_exercise_row_${item.id}'),
            item: item,
            selected: _selectedById.containsKey(item.id),
            onTap: () => _toggle(item),
          );
        },
      );
    }

    return Container(
      height:
          MediaQuery.sizeOf(context).height *
          AppLibraryTokens.pickerHeightFactor,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      padding: EdgeInsets.only(
        left: AppStatsTokens.sheetHorizontal,
        right: AppStatsTokens.sheetHorizontal,
        top: AppStatsTokens.sheetTop,
        bottom: AppStatsTokens.sheetBottom + bottomInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: AppSizing.handleWidth,
              height: AppSizing.handleHeight,
              decoration: BoxDecoration(
                color: context.semanticColors.line,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
            ),
          ),
          const SizedBox(height: AppStatsTokens.sheetGap),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    ExerciseFilterStrings.addExercises,
                    style: AppTextStyles.headlineMd.copyWith(
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ),
              AppWhiteSpace.wMd,
              const AppSheetCloseButton(),
            ],
          ),
          const SizedBox(height: AppStatsTokens.sheetGap),
          Row(
            children: [
              Expanded(
                child: _PickerSearchField(
                  controller: _searchController,
                  onChanged: notifier.updateSearchQuery,
                ),
              ),
              AppWhiteSpace.wSm,
              ExerciseFilterButton(
                key: const ValueKey('add_exercise_filters'),
                count: filters.sheetFilterCount,
                onPressed: _openFilters,
              ),
            ],
          ),
          AppWhiteSpace.hControlGap,
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (index, item) in _chips.indexed) ...[
                  if (index > 0) AppWhiteSpace.wSm,
                  _QuickChip(
                    key: ValueKey('add_exercise_chip_${item.label}'),
                    label: item.label,
                    selected: identical(item, chip),
                    onTap: () => _select(item, filters),
                  ),
                ],
              ],
            ),
          ),
          AppWhiteSpace.hSm,
          Expanded(child: body),
          AppWhiteSpace.hSm,
          ExerciseSheetActions(
            secondary: FilledButton.icon(
              key: const ValueKey('add_exercise_custom'),
              style: AppPillButtons.secondary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size(
                    AppSizing.minTouchTarget,
                    AppStatsTokens.primaryButtonHeight,
                  ),
                ),
              ),
              onPressed: _creating ? null : _createExercise,
              icon: SvgPicture.asset(
                OutlinedSvgAssets.plus,
                width: AppSizing.iconS,
                height: AppSizing.iconS,
                colorFilter: ColorFilter.mode(cs.onSurface, BlendMode.srcIn),
              ),
              label: const Text(ExerciseFilterStrings.custom),
            ),
            primary: FilledButton(
              key: const ValueKey('add_exercise_confirm'),
              style: AppPillButtons.primary(context),
              onPressed: count == 0 ? null : _confirm,
              child: Text(
                ExerciseFilterStrings.addCount(count),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerSearchField extends StatelessWidget {
  const _PickerSearchField({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppLibraryTokens.searchRadius),
          borderSide: BorderSide(color: color, width: width),
        );
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppLibraryTokens.searchHeight,
      ),
      child: TextField(
        key: const ValueKey('add_exercise_search'),
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: cs.surface,
          hintText: AppStrings.searchExercises,
          hintStyle: AppTextStyles.bodyMd.copyWith(color: cs.onSurfaceVariant),
          prefixIcon: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compact),
            child: SvgPicture.asset(
              OutlinedSvgAssets.magnifyingGlass,
              width: AppSizing.iconS,
              height: AppSizing.iconS,
              colorFilter: ColorFilter.mode(
                cs.onSurfaceVariant,
                BlendMode.srcIn,
              ),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: AppSizing.minTouchTarget,
            minHeight: AppSizing.iconS,
          ),
          contentPadding: const EdgeInsets.symmetric(
            vertical: AppSpacing.controlGap,
          ),
          border: border(context.semanticColors.line),
          enabledBorder: border(context.semanticColors.line),
          focusedBorder: border(
            context.semanticColors.blueText,
            AppSizing.strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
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
      inMutuallyExclusiveGroup: true,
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
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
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
      ),
    );
  }
}

/// Thumb, name, "Chest · barbell" and a check square.
class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });
  final ExerciseListItem item;
  final bool selected;
  final VoidCallback onTap;

  static String meta(ExerciseListItem item) {
    final muscle = item.muscleGroups.isEmpty
        ? ''
        : item.muscleGroups.first.label;
    final equipment = item.equipment == null
        ? ''
        : ExerciseFilterStrings.equipment(item.equipment!).toLowerCase();
    return LibraryStrings.meta([
      muscle,
      equipment,
      if (item.isCustom) LibraryStrings.custom.toLowerCase(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final meta = _PickerRow.meta(item);
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(
            AppLibraryTokens.pickerTileRadius,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppLibraryTokens.pickerRowVertical / 2,
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: AppLibraryTokens.pickerTileSize,
                    height: AppLibraryTokens.pickerTileSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.semanticColors.surface2,
                      borderRadius: BorderRadius.circular(
                        AppLibraryTokens.pickerTileRadius,
                      ),
                    ),
                    child: SvgPicture.asset(
                      LibraryExerciseRow.icon(item.equipment),
                      width: AppLibraryTokens.pickerTileIconSize,
                      height: AppLibraryTokens.pickerTileIconSize,
                      colorFilter: ColorFilter.mode(
                        cs.onSurface,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
                AppWhiteSpace.wControlGap,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.body,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: AppLibraryTokens.rowTextGap),
                        Text(
                          meta,
                          style: AppTextStyles.bodySm.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AppWhiteSpace.wControlGap,
                AnimatedContainer(
                  duration: AppDurations.segmentedControl,
                  width: AppLibraryTokens.pickerCheckSize,
                  height: AppLibraryTokens.pickerCheckSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? cs.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      AppLibraryTokens.pickerCheckRadius,
                    ),
                    border: selected
                        ? null
                        : Border.all(
                            color: context.semanticColors.line,
                            width: AppSizing.strokeWidth,
                          ),
                  ),
                  child: selected
                      ? SvgPicture.asset(
                          OutlinedSvgAssets.checkBold,
                          width: AppLibraryTokens.pickerCheckIconSize,
                          height: AppLibraryTokens.pickerCheckIconSize,
                          colorFilter: ColorFilter.mode(
                            cs.onPrimary,
                            BlendMode.srcIn,
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryLoading extends StatelessWidget {
  const _LibraryLoading();

  @override
  Widget build(BuildContext context) => Center(
    key: const ValueKey('exercise_picker_library_loading'),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Semantics(
        liveRegion: true,
        child: Text(
          AppStrings.exerciseLibraryLoading,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMd.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );
}
