import 'package:aedify/features/exercise_library/presentation/widgets/exercise_search_empty_state.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_filters_sheet.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_filter_button.dart';
import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/presentation/library_strings.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/library_exercise_row.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/library_shortcut_cards.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_library_style.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/app_bottom_navigation_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Browses local exercises as a standalone page or inside the library hub.
class ExerciseLibraryScreen extends ConsumerStatefulWidget {
  const ExerciseLibraryScreen({super.key, this.embedded = false, this.header});
  final bool embedded;

  /// Replaces the standalone heading (the Library hub passes its own).
  final Widget? header;

  @override
  ConsumerState<ExerciseLibraryScreen> createState() =>
      _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends ConsumerState<ExerciseLibraryScreen> {
  late final TextEditingController _searchController;
  final _searchFocus = FocusNode();
  bool _creating = false;
  bool _openingBodymap = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref
          .read(AppProviders.exerciseSearchControllerProvider)
          .filters
          .searchQuery,
    );
  }

  @override
  void dispose() {
    _searchFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createExercise({String? name}) async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      await context.pushNamed<bool>(
        AppRoutes.customExerciseCreate().name,
        queryParameters: {
          if (name != null && name.trim().isNotEmpty)
            AppRoutes.customExerciseNameParameter:
                ExerciseFilterStrings.nameFromQuery(name),
        },
      );
      if (mounted) {
        await ref
            .read(AppProviders.exerciseSearchControllerProvider.notifier)
            .reload();
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _openFilters() async {
    final notifier = ref.read(
      AppProviders.exerciseSearchControllerProvider.notifier,
    );
    final chosen = await ExerciseFiltersSheet.show(
      context,
      initial: ref.read(AppProviders.exerciseSearchControllerProvider).filters,
      count: notifier.count,
    );
    if (chosen != null && mounted) await notifier.updateFilters(chosen);
  }

  Future<void> _openBodymap() async {
    if (_openingBodymap) return;
    setState(() => _openingBodymap = true);
    try {
      await context.pushNamed(AppRoutes.bodymap().name);
    } finally {
      if (mounted) setState(() => _openingBodymap = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(AppProviders.exerciseSearchControllerProvider, (previous, next) {
      final query = next.filters.searchQuery;
      if (previous?.filters.searchQuery != query &&
          !_searchFocus.hasFocus &&
          _searchController.text != query) {
        _searchController.value = TextEditingValue(
          text: query,
          selection: TextSelection.collapsed(offset: query.length),
        );
      }
    });
    final search = ref.watch(AppProviders.exerciseSearchControllerProvider);
    final notifier = ref.read(
      AppProviders.exerciseSearchControllerProvider.notifier,
    );
    final clearance = widget.embedded
        ? AppBottomNavigationScope.contentClearance(
            context,
            fallback: AppSpacing.lg,
          )
        : AppBottomNavigationScope.contentClearanceWithFloatingActionButton(
            context,
            fallback: AppSpacing.xxxl * 2,
          );
    final savedWorkouts = ref
        .watch(AppProviders.savedWorkoutLibraryControllerProvider)
        .asData
        ?.value;
    final selectedChip = _FilterChipData.selected(search.filters);
    final bodymapLabel = LibraryStrings.muscles(search.filters.muscles);
    final content = SafeArea(
      top: !widget.embedded,
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppExerciseLibraryTokens.maxContentWidth,
          ),
          child: CustomScrollView(
            key: const ValueKey('exercise_library_scroll'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.marginMobile,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.header case final header?)
                        header
                      else ...[
                        AppWhiteSpace.hMd,
                        Semantics(
                          header: true,
                          child: Text(
                            AppStrings.exerciseLibrary,
                            style: AppTextStyles.pageTitle.copyWith(
                              color: context.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                      AppWhiteSpace.hMd,
                      Row(
                        children: [
                          Expanded(
                            child: _SearchField(
                              controller: _searchController,
                              focusNode: _searchFocus,
                              onChanged: notifier.updateSearchQuery,
                            ),
                          ),
                          AppWhiteSpace.wSm,
                          ExerciseFilterButton(
                            key: const ValueKey('exercise_library_filters'),
                            count: search.filters.sheetFilterCount,
                            onPressed: _openFilters,
                          ),
                        ],
                      ),
                      AppWhiteSpace.hMd,
                      _MuscleGroupChips(
                        selectedBucket: search.filters.muscleGroup,
                        selectedModality: search.filters.modality,
                        bodymapMuscles: search.filters.muscles,
                        onClearBodymap: () => notifier.updateFilters(
                          search.filters.copyWith(muscles: const {}),
                        ),
                        onSelected: (bucket, modality) =>
                            notifier.updateFilters(
                              search.filters.copyWith(
                                muscleGroup: bucket,
                                modality: modality,
                                muscles: const {},
                                clearMuscleGroup: bucket == null,
                                clearModality: modality == null,
                              ),
                            ),
                      ),
                      AppWhiteSpace.hMd,
                      LibraryShortcutCards(
                        onBodymap: _openingBodymap ? null : _openBodymap,
                        onSavedWorkouts: () => context.pushNamed(
                          AppRoutes.savedWorkoutLibrary().name,
                        ),
                        savedWorkoutCount:
                            savedWorkouts == null || savedWorkouts.isLoading
                            ? null
                            : savedWorkouts.items.length,
                      ),
                      AppWhiteSpace.hLg,
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: AppSpacing.sm,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              bodymapLabel ??
                                  (selectedChip == null ||
                                          selectedChip.muscleBucket == null &&
                                              selectedChip.modality == null
                                      ? LibraryStrings.allExercises
                                      : selectedChip.label),
                              style: AppTextStyles.titleMd.copyWith(
                                color: context.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          if (!search.isLoading &&
                              search.errorCode == null &&
                              !search.isEmpty)
                            Text(
                              LibraryStrings.results(search.items.length),
                              key: const ValueKey('exercise_library_count'),
                              style: AppTextStyles.labelSm.copyWith(
                                color: context.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                        ],
                      ),
                      AppWhiteSpace.hXs,
                    ],
                  ),
                ),
              ),
              if (search.isLoading)
                const SliverToBoxAdapter(
                  child: SizedBox(
                    height: AppSpacing.xxxl * 2,
                    child: Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: AppStrings.loading,
                      ),
                    ),
                  ),
                )
              else if (search.errorCode != null)
                SliverToBoxAdapter(
                  child: _LibraryMessage(
                    title: AppStrings.exerciseLibraryLoadFailed,
                    icon: OutlinedSvgAssets.exclamationCircle,
                    actionLabel: AppStrings.tryAgain,
                    onAction: notifier.reload,
                  ),
                )
              else if (search.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.marginMobile,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: ExerciseSearchEmptyState(
                      query: search.filters.searchQuery,
                      activeFilters: ExerciseFilterStrings.activeLabels(
                        search.filters,
                        chip:
                            bodymapLabel ??
                            (selectedChip?.isAll ?? true
                                ? null
                                : selectedChip!.label),
                      ),
                      onCreate: _creating
                          ? null
                          : () => _createExercise(
                              name: search.filters.searchQuery,
                            ),
                      onClearFilters: _hasFilters(search.filters)
                          ? notifier.clearFiltersKeepingSearch
                          : null,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.marginMobile,
                  ),
                  sliver: SliverList.builder(
                    itemCount: search.items.length,
                    itemBuilder: (context, index) {
                      final item = search.items[index];
                      return LibraryExerciseRow(
                        item: item,
                        onTap: () => context.pushNamed(
                          AppRoutes.exerciseDetail().name,
                          pathParameters: {'id': '${item.id}'},
                        ),
                        onFavorite: () =>
                            notifier.setFavorite(item.id, !item.isFavorite),
                      );
                    },
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(
                  key: const ValueKey(
                    'exercise_library_bottom_navigation_clearance',
                  ),
                  height: clearance,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (widget.embedded) return content;
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: content,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          bottom: AppBottomNavigationScope.floatingActionButtonLift(context),
        ),
        child: FloatingActionButton(
          key: const Key('create_action_fab'),
          tooltip: AppStrings.createCustomExercise,
          onPressed: _creating ? null : _createExercise,
          backgroundColor: ExerciseLibraryStyle.actionFill(context),
          foregroundColor: ExerciseLibraryStyle.actionForeground(context),
          elevation: 0,
          child: SvgPicture.asset(
            OutlinedSvgAssets.plusSmall,
            width: AppSizing.iconMd,
            height: AppSizing.iconMd,
            colorFilter: ColorFilter.mode(
              ExerciseLibraryStyle.actionForeground(context),
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppLibraryTokens.searchRadius),
      borderSide: BorderSide(color: context.semanticColors.line),
    );
    return Semantics(
      label: AppStrings.searchExercises,
      child: TextField(
        key: const ValueKey('exercise_library_search'),
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: (_) => focusNode.unfocus(),
        onTapOutside: (_) => focusNode.unfocus(),
        textInputAction: TextInputAction.search,
        style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
        decoration: InputDecoration(
          hintText: AppStrings.searchExercises,
          hintStyle: AppTextStyles.bodyMd.copyWith(color: cs.onSurfaceVariant),
          prefixIcon: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.roomy),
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
          ),
          prefixIconConstraints: const BoxConstraints(
            minHeight: AppLibraryTokens.searchHeight,
          ),
          constraints: const BoxConstraints(
            minHeight: AppLibraryTokens.searchHeight,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(
              color: context.semanticColors.blueText,
              width: AppSizing.strokeWidth,
            ),
          ),
          filled: true,
          fillColor: cs.surfaceContainerLowest,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.roomy,
            vertical: AppSpacing.roomy,
          ),
        ),
      ),
    );
  }
}

/// Whether anything besides the search text narrows the list.
bool _hasFilters(ExerciseFilterState filters) =>
    filters.muscleGroup != null ||
    filters.modality != null ||
    filters.muscles.isNotEmpty ||
    filters.hasSheetFilters;

class _FilterChipData {
  const _FilterChipData({
    required this.label,
    this.muscleBucket,
    this.modality,
  });
  final String label;
  final BodymapBucket? muscleBucket;
  final ExerciseModality? modality;

  bool get isAll => muscleBucket == null && modality == null;

  /// The chip matching [filters], if any.
  static _FilterChipData? selected(ExerciseFilterState filters) => items
      .where(
        (chip) =>
            chip.muscleBucket == filters.muscleGroup &&
            chip.modality == filters.modality,
      )
      .firstOrNull;

  static const items = [
    _FilterChipData(label: AppStrings.filterAll),
    _FilterChipData(
      label: AppStrings.filterChest,
      muscleBucket: BodymapBucket.chest,
    ),
    _FilterChipData(
      label: AppStrings.filterBack,
      muscleBucket: BodymapBucket.back,
    ),
    _FilterChipData(
      label: AppStrings.filterLegs,
      muscleBucket: BodymapBucket.quads,
    ),
    _FilterChipData(
      label: AppStrings.filterShoulders,
      muscleBucket: BodymapBucket.shoulders,
    ),
    _FilterChipData(
      label: AppStrings.filterArms,
      muscleBucket: BodymapBucket.biceps,
    ),
    _FilterChipData(
      label: AppStrings.filterCore,
      muscleBucket: BodymapBucket.core,
    ),
    _FilterChipData(
      label: AppStrings.filterCardio,
      modality: ExerciseModality.cardio,
    ),
  ];
}

class _MuscleGroupChips extends StatelessWidget {
  const _MuscleGroupChips({
    required this.selectedBucket,
    required this.selectedModality,
    required this.bodymapMuscles,
    required this.onClearBodymap,
    required this.onSelected,
  });
  final BodymapBucket? selectedBucket;
  final ExerciseModality? selectedModality;

  /// Muscles chosen on the body map; shown first as one removable chip.
  final Set<BodymapBucket> bodymapMuscles;
  final VoidCallback onClearBodymap;
  final void Function(BodymapBucket?, ExerciseModality?) onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final bodymap = LibraryStrings.muscles(bodymapMuscles);
    final choices = <Widget>[
      if (bodymap != null)
        _BodymapChip(label: bodymap, onClear: onClearBodymap),
      ..._FilterChipData.items.map((chip) {
        final selected =
            bodymap == null &&
            chip.muscleBucket == selectedBucket &&
            chip.modality == selectedModality;
        return MergeSemantics(
          child: Semantics(
            selected: selected,
            inMutuallyExclusiveGroup: true,
            child: TextButton(
              key: ValueKey('exercise_library_filter_${chip.label}'),
              onPressed: () => onSelected(chip.muscleBucket, chip.modality),
              style: TextButton.styleFrom(
                foregroundColor: selected ? cs.surface : cs.onSurface,
                backgroundColor: selected
                    ? cs.onSurface
                    : cs.surfaceContainerLowest,
                minimumSize: const Size(
                  AppLibraryTokens.chipHeight,
                  AppLibraryTokens.chipHeight,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppLibraryTokens.chipHorizontal,
                ),
                textStyle: AppTextStyles.labelMd.copyWith(
                  fontSize: AppFontSizes.sm,
                  fontWeight: FontWeight.w500,
                  inherit: false,
                ),
                shape: StadiumBorder(
                  side: selected
                      ? BorderSide.none
                      : BorderSide(color: context.semanticColors.line),
                ),
              ),
              child: Text(chip.label),
            ),
          ),
        );
      }),
    ];
    final largeText =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
        AppFontSizes.sm * AppExerciseLibraryTokens.largeTextBreakpoint;
    if (largeText) {
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: choices,
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < choices.length; index++) ...[
            if (index > 0) AppWhiteSpace.wSm,
            choices[index],
          ],
        ],
      ),
    );
  }
}

/// The body-map choice ("Chest, Back") as a selected chip; tapping it
/// removes the choice.
class _BodymapChip extends StatelessWidget {
  const _BodymapChip({required this.label, required this.onClear});
  final String label;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      button: true,
      selected: true,
      excludeSemantics: true,
      label: LibraryStrings.removeMuscles(label),
      child: TextButton.icon(
        key: const ValueKey('exercise_library_filter_bodymap'),
        onPressed: onClear,
        iconAlignment: IconAlignment.end,
        style: TextButton.styleFrom(
          foregroundColor: cs.surface,
          backgroundColor: cs.onSurface,
          minimumSize: const Size(
            AppLibraryTokens.chipHeight,
            AppLibraryTokens.chipHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppLibraryTokens.chipHorizontal,
          ),
          textStyle: AppTextStyles.labelMd.copyWith(
            fontSize: AppFontSizes.sm,
            fontWeight: FontWeight.w500,
            inherit: false,
          ),
          shape: const StadiumBorder(),
        ),
        icon: SvgPicture.asset(
          OutlinedSvgAssets.xMark,
          width: AppSizing.iconS,
          height: AppSizing.iconS,
          colorFilter: ColorFilter.mode(cs.surface, BlendMode.srcIn),
        ),
        label: Text(label),
      ),
    );
  }
}

class _LibraryMessage extends StatelessWidget {
  const _LibraryMessage({
    required this.title,
    required this.icon,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.lg,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: SvgPicture.asset(
            icon,
            width: AppSizing.iconXxl,
            height: AppSizing.iconXxl,
            colorFilter: ColorFilter.mode(
              context.colorScheme.onSurfaceVariant,
              BlendMode.srcIn,
            ),
          ),
        ),
        AppWhiteSpace.hMd,
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: ExerciseLibraryStyle.title(context),
          ),
        ),
        if (onAction != null && actionLabel != null) ...[
          AppWhiteSpace.hMd,
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: ExerciseLibraryStyle.accent(context),
              minimumSize: const Size.fromHeight(
                AppExerciseLibraryTokens.controlSize,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.controlGap,
              ),
              textStyle: ExerciseLibraryStyle.label(
                context,
              ).copyWith(inherit: false),
            ),
            child: Text(actionLabel!, textAlign: TextAlign.center),
          ),
        ],
      ],
    ),
  );
}
