import 'package:aedify/features/programmes/presentation/widgets/workout_source_label.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/presentation/widgets/archive_item_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/delete_item_dialog.dart';
import 'package:aedify/features/programmes/application/saved_workout_library_controller.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/create_template_sheet.dart';
import 'package:aedify/features/programmes/presentation/widgets/saved_workout_list_tile.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/components/create_action_fab.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/presentation/widgets/saved_workout_library_style.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/app_bottom_navigation_scope.dart';

/// Which saved workouts the list shows.
enum SavedWorkoutFilter {
  all(AppStrings.filterAll),
  favourites(PlanStrings.favourites),
  aiGenerated(AppStrings.aiGenerated),
  custom(AppStrings.custom),
  archived(PlanStrings.archived);

  const SavedWorkoutFilter(this.label);

  final String label;

  bool matches(SavedWorkoutListItem item) => switch (this) {
    SavedWorkoutFilter.all => !item.isArchived,
    SavedWorkoutFilter.favourites => !item.isArchived && item.isFavorite,
    SavedWorkoutFilter.aiGenerated =>
      !item.isArchived && WorkoutSourceLabel.isAiGenerated(item.source),
    SavedWorkoutFilter.custom =>
      !item.isArchived && WorkoutSourceLabel.isCustom(item.source),
    SavedWorkoutFilter.archived => item.isArchived,
  };
}

class SavedWorkoutLibraryScreen extends ConsumerStatefulWidget {
  const SavedWorkoutLibraryScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<SavedWorkoutLibraryScreen> createState() =>
      _SavedWorkoutLibraryScreenState();
}

class _SavedWorkoutLibraryScreenState
    extends ConsumerState<SavedWorkoutLibraryScreen> {
  SavedWorkoutFilter _filter = SavedWorkoutFilter.all;

  bool get embedded => widget.embedded;

  SavedWorkoutLibraryController get _controller =>
      ref.read(AppProviders.savedWorkoutLibraryControllerProvider.notifier);

  double _bottomClearance(BuildContext context) => embedded
      ? AppBottomNavigationScope.contentClearance(
          context,
          fallback: AppSpacing.lg,
        )
      : AppBottomNavigationScope.contentClearanceWithFloatingActionButton(
          context,
          fallback: AppSpacing.xxl + AppSpacing.xl,
        );

  Future<void> _create(BuildContext context) async {
    await CreateTemplateSheet.openBuilder(context, ref);
    if (mounted) await _controller.reload();
  }

  Future<void> _duplicate(SavedWorkoutListItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = await _controller.duplicateWorkout(
      item.id,
      name: PlanStrings.copyName(item.name),
    );
    if (!messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          copied
              ? PlanStrings.workoutDuplicated
              : PlanStrings.workoutDuplicateFailed,
        ),
      ),
    );
  }

  void _onAction(SavedWorkoutListItem item, SavedWorkoutCardAction action) {
    switch (action) {
      case SavedWorkoutCardAction.favourite:
        _controller.setFavorite(item.id, isFavorite: !item.isFavorite);
      case SavedWorkoutCardAction.edit:
        context.pushNamed(
          AppRoutes.workoutBuilderEdit().name,
          pathParameters: {'id': item.id},
        );
      case SavedWorkoutCardAction.duplicate:
        _duplicate(item);
      case SavedWorkoutCardAction.restore:
        _controller.restoreWorkout(item.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(PlanStrings.workoutRestored)),
        );
      case SavedWorkoutCardAction.archive:
        showDialog(
          context: context,
          builder: (_) => ArchiveItemDialog(
            title: AppStrings.archiveSavedWorkoutConfirm,
            message: DialogStrings.archiveWorkoutMessage,
            confirmLabel: AppStrings.archiveWorkout,
            onConfirm: () {
              _controller.archiveWorkout(item.id);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text(AppStrings.savedWorkoutArchived)),
              );
            },
          ),
        );
      case SavedWorkoutCardAction.delete:
        showDialog(
          context: context,
          builder: (_) => DeleteItemDialog(
            title: AppStrings.deleteSavedWorkoutConfirm,
            message: DialogStrings.deleteWorkoutMessage,
            onConfirm: () {
              _controller.deleteWorkout(item.id);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text(AppStrings.workoutDeleted)),
              );
            },
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(
      AppProviders.savedWorkoutLibraryControllerProvider,
    );

    final clearance = _bottomClearance(context);
    return Scaffold(
      key: const Key('saved_workout_library_screen'),
      backgroundColor: context.colorScheme.surface,
      floatingActionButton: embedded
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: AppBottomNavigationScope.floatingActionButtonLift(
                  context,
                ),
              ),
              child: CreateActionFab(onPressed: () => _create(context)),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLibraryTokens.maxContentWidth,
          ),
          child: asyncState.when(
            loading: () =>
                _LibraryMessage(bottomClearance: clearance, loading: true),
            error: (error, stack) => _LibraryMessage(
              bottomClearance: clearance,
              error: true,
              heading: AppStrings.workoutLibraryLoadFailed,
              icon: OutlinedSvgAssets.exclamationCircle,
              onRetry: _controller.reload,
            ),
            data: (state) {
              if (state.isLoading) {
                return _LibraryMessage(
                  bottomClearance: clearance,
                  loading: true,
                );
              }
              if (state.errorCode != null) {
                return _LibraryMessage(
                  bottomClearance: clearance,
                  error: true,
                  icon: OutlinedSvgAssets.exclamationCircle,
                  heading:
                      state.errorMessage ?? AppStrings.workoutLibraryLoadFailed,
                  onRetry: _controller.reload,
                );
              }
              if (state.isEmpty) {
                return _LibraryMessage(
                  bottomClearance: clearance,
                  heading: AppStrings.noSavedWorkoutsYet,
                  message: AppStrings.noSavedWorkoutsYetHint,
                  icon: OutlinedSvgAssets.clipboardDocumentList,
                );
              }
              final visible = state.items.where(_filter.matches).toList();
              return _ListView(
                items: visible,
                filter: _filter,
                bottomClearance: clearance,
                onFilter: (filter) => setState(() => _filter = filter),
                onTap: (id) => context.pushNamed(
                  AppRoutes.workoutDetail().name,
                  pathParameters: {'workoutId': id},
                ),
                onAction: _onAction,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LibraryMessage extends StatelessWidget {
  const _LibraryMessage({
    required this.bottomClearance,
    this.loading = false,
    this.error = false,
    this.heading,
    this.message,
    this.icon,
    this.onRetry,
  });

  final double bottomClearance;
  final bool loading;
  final bool error;
  final String? heading;
  final String? message;
  final String? icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final minHeight =
          (constraints.maxHeight - AppSpacing.xl - bottomClearance).clamp(
            0.0,
            double.infinity,
          );
      return SingleChildScrollView(
        key: const Key('saved_workout_library_message'),
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: AppSpacing.xl,
          bottom: bottomClearance,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Center(
            child: Semantics(
              liveRegion: error,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading)
                    const CircularProgressIndicator(
                      semanticsLabel: AppStrings.loading,
                    )
                  else if (icon != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: context.colorScheme.surfaceContainerLow,
                        shape: BoxShape.circle,
                      ),
                      child: SvgPicture.asset(
                        icon!,
                        width: AppSizing.iconLg,
                        height: AppSizing.iconLg,
                        colorFilter: ColorFilter.mode(
                          error
                              ? context.colorScheme.error
                              : SavedWorkoutLibraryStyle.accent(context),
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  if (heading != null) ...[
                    AppWhiteSpace.hMd,
                    Text(
                      heading!,
                      textAlign: TextAlign.center,
                      style: SavedWorkoutLibraryStyle.heading(context),
                    ),
                  ],
                  if (message != null) ...[
                    AppWhiteSpace.hSm,
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: SavedWorkoutLibraryStyle.body(context),
                    ),
                  ],
                  if (onRetry != null) ...[
                    AppWhiteSpace.hMd,
                    FilledButton(
                      onPressed: onRetry,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppLibraryTokens.controlSize,
                        ),
                        foregroundColor:
                            SavedWorkoutLibraryStyle.actionForeground(context),
                        backgroundColor: SavedWorkoutLibraryStyle.actionFill(
                          context,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.buttonVertical,
                        ),
                        textStyle: SavedWorkoutLibraryStyle.label(
                          context,
                        ).copyWith(inherit: false),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(AppStrings.retry),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _ListView extends StatelessWidget {
  const _ListView({
    required this.items,
    required this.filter,
    required this.bottomClearance,
    required this.onFilter,
    required this.onTap,
    required this.onAction,
  });

  final List<SavedWorkoutListItem> items;
  final SavedWorkoutFilter filter;
  final double bottomClearance;
  final ValueChanged<SavedWorkoutFilter> onFilter;
  final ValueChanged<String> onTap;
  final void Function(SavedWorkoutListItem, SavedWorkoutCardAction) onAction;

  @override
  Widget build(BuildContext context) {
    final emptyCopy = switch (filter) {
      SavedWorkoutFilter.favourites => (
        PlanStrings.noFavouritesYet,
        PlanStrings.noFavouritesHint,
      ),
      SavedWorkoutFilter.archived => (
        PlanStrings.noArchivedWorkouts,
        PlanStrings.noArchivedHint,
      ),
      SavedWorkoutFilter.aiGenerated => (
        PlanStrings.noAiWorkouts,
        PlanStrings.noAiWorkoutsHint,
      ),
      SavedWorkoutFilter.custom => (
        PlanStrings.noCustomWorkouts,
        PlanStrings.noCustomWorkoutsHint,
      ),
      SavedWorkoutFilter.all => (
        AppStrings.noSavedWorkoutsYet,
        AppStrings.noSavedWorkoutsYetHint,
      ),
    };
    return ListView.builder(
      key: const Key('saved_workout_library_list'),
      padding: EdgeInsets.only(
        left: AppSpacing.marginMobile,
        top: AppPlanTokens.sectionGap,
        right: AppSpacing.marginMobile,
        bottom: bottomClearance,
      ),
      itemCount: items.isEmpty ? 2 : items.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppPlanTokens.sectionGap),
            child: _FilterChips(selected: filter, onSelected: onFilter),
          );
        }
        if (items.isEmpty) {
          return Padding(
            key: ValueKey('saved_workout_filter_empty_${filter.name}'),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Column(
              children: [
                Text(
                  emptyCopy.$1,
                  textAlign: TextAlign.center,
                  style: SavedWorkoutLibraryStyle.heading(context),
                ),
                AppWhiteSpace.hSm,
                Text(
                  emptyCopy.$2,
                  textAlign: TextAlign.center,
                  style: SavedWorkoutLibraryStyle.body(context),
                ),
              ],
            ),
          );
        }
        final item = items[index - 1];
        return Padding(
          padding: EdgeInsets.only(
            bottom: index < items.length ? AppPlanTokens.listGap : 0,
          ),
          child: SavedWorkoutListTile(
            item: item,
            onTap: () => onTap(item.id),
            onAction: (action) => onAction(item, action),
          ),
        );
      },
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final SavedWorkoutFilter selected;
  final ValueChanged<SavedWorkoutFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      label: PlanStrings.filterWorkouts,
      container: true,
      child: Wrap(
        spacing: AppPlanTokens.filterGap,
        runSpacing: AppPlanTokens.filterGap,
        children: [
          for (final filter in SavedWorkoutFilter.values)
            MergeSemantics(
              child: Semantics(
                selected: filter == selected,
                inMutuallyExclusiveGroup: true,
                child: TextButton(
                  key: ValueKey('saved_workout_filter_${filter.name}'),
                  onPressed: () => onSelected(filter),
                  style: TextButton.styleFrom(
                    foregroundColor: filter == selected
                        ? cs.surface
                        : cs.onSurface,
                    backgroundColor: filter == selected
                        ? cs.onSurface
                        : cs.surfaceContainerLowest,
                    minimumSize: const Size(
                      AppLibraryTokens.chipHeight,
                      AppLibraryTokens.chipHeight,
                    ),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppLibraryTokens.chipHorizontal,
                    ),
                    textStyle: AppTextStyles.labelMd.copyWith(
                      fontSize: AppFontSizes.sm,
                      fontWeight: FontWeight.w500,
                      inherit: false,
                    ),
                    shape: StadiumBorder(
                      side: filter == selected
                          ? BorderSide.none
                          : BorderSide(color: context.semanticColors.line),
                    ),
                  ),
                  child: Text(filter.label),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
