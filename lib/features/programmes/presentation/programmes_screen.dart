import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/application/plan_overview.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/saved_workout_library_screen.dart';
import 'package:aedify/features/programmes/presentation/widgets/archive_item_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/delete_item_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/plan_active_programme.dart';
import 'package:aedify/features/programmes/presentation/widgets/plan_widgets.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/app_bottom_navigation_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Plan tab: the active programme's week, other programmes, and saved
/// workouts.
class ProgrammesScreen extends ConsumerStatefulWidget {
  const ProgrammesScreen({super.key});

  @override
  ConsumerState<ProgrammesScreen> createState() => _ProgrammesScreenState();
}

class _ProgrammesScreenState extends ConsumerState<ProgrammesScreen> {
  int _tab = 0;
  bool _creating = false;

  bool get _onSavedWorkouts => _tab == 1;

  Future<void> _create() async {
    if (_creating) return;
    if (!_onSavedWorkouts) {
      await context.pushNamed(AppRoutes.programmeBuilderCreate().name);
      return;
    }
    setState(() => _creating = true);
    try {
      await context.pushNamed<bool>(AppRoutes.workoutBuilderCreate().name);
      if (!mounted) return;
      await ref
          .read(AppProviders.savedWorkoutLibraryControllerProvider.notifier)
          .reload();
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final topInset =
        (AppSizing.homeContentTopOffset - MediaQuery.paddingOf(context).top)
            .clamp(0.0, AppSizing.homeContentTopOffset)
            .toDouble();
    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.marginMobile,
                right: AppSpacing.marginMobile,
                top: topInset,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PlanHeader(
                    creating: _creating,
                    createLabel: _onSavedWorkouts
                        ? AppStrings.createWorkout
                        : PlanStrings.newProgram,
                    onCreate: _create,
                  ),
                  const SizedBox(height: AppPlanTokens.sectionGap),
                  PlanSegmentedTabs(
                    labels: const [
                      AppStrings.programmes,
                      PlanStrings.savedWorkouts,
                    ],
                    selectedIndex: _tab,
                    onSelected: (index) {
                      if (index == _tab) return;
                      FocusManager.instance.primaryFocus?.unfocus();
                      setState(() => _tab = index);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: _onSavedWorkouts
                  ? const SavedWorkoutLibraryScreen(
                      key: ValueKey('plan_saved_workouts_pane'),
                      embedded: true,
                    )
                  : const _ProgramsPane(key: ValueKey('plan_programs_pane')),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanHeader extends StatelessWidget {
  const _PlanHeader({
    required this.creating,
    required this.createLabel,
    required this.onCreate,
  });

  final bool creating;
  final String createLabel;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              AppStrings.navPlan,
              style: AppTextStyles.pageTitle.copyWith(color: cs.onSurface),
            ),
          ),
        ),
        AppWhiteSpace.wControlGap,
        IconButton.filled(
          key: const ValueKey('plan_create_action'),
          tooltip: createLabel,
          onPressed: creating ? null : onCreate,
          style: IconButton.styleFrom(
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            fixedSize: const Size.square(AppPlanTokens.headerControlSize),
            shape: const CircleBorder(),
          ),
          icon: creating
              ? SizedBox.square(
                  dimension: AppSizing.iconSm,
                  child: CircularProgressIndicator(
                    color: cs.onPrimary,
                    strokeWidth: AppSizing.strokeWidth,
                    semanticsLabel: AppStrings.loading,
                  ),
                )
              : SvgPicture.asset(
                  OutlinedSvgAssets.plus,
                  width: AppSizing.iconSm,
                  height: AppSizing.iconSm,
                  colorFilter: ColorFilter.mode(cs.onPrimary, BlendMode.srcIn),
                ),
        ),
      ],
    );
  }
}

class _ProgramsPane extends ConsumerStatefulWidget {
  const _ProgramsPane({super.key});

  @override
  ConsumerState<_ProgramsPane> createState() => _ProgramsPaneState();
}

class _ProgramsPaneState extends ConsumerState<_ProgramsPane> {
  void _reload() => ref
      .read(AppProviders.programmeLibraryControllerProvider.notifier)
      .reload();

  void _open(ProgrammeListItem item) => context.pushNamed(
    (item.status == ProgramStatus.draft
            ? AppRoutes.programmeBuilderEdit()
            : AppRoutes.programmeCalendar())
        .name,
    pathParameters: {'id': item.id},
  );

  void _openWorkout(ProgrammeListItem item, String workoutId) =>
      context.pushNamed(
        AppRoutes.programmeWorkoutDetail().name,
        pathParameters: {'programId': item.id, 'workoutId': workoutId},
      );

  void _onAction(ProgrammeListItem item, PlanProgramAction action) {
    switch (action) {
      case PlanProgramAction.edit:
        context.pushNamed(
          AppRoutes.programmeBuilderEdit().name,
          pathParameters: {'id': item.id},
        );
      case PlanProgramAction.toggleActive:
        _toggleActive(item);
      case PlanProgramAction.archive:
        _showArchiveDialog(item);
      case PlanProgramAction.delete:
        _showDeleteDialog(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(
      AppProviders.programmeLibraryControllerProvider,
    );
    return asyncState.when(
      loading: () => const AppBottomNavigationContentInset(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => AppBottomNavigationContentInset(
        child: _ErrorView(
          message: AppStrings.programmesLoadFailed,
          onRetry: _reload,
        ),
      ),
      data: (state) {
        if (state.isLoading) {
          return const AppBottomNavigationContentInset(
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.errorCode != null) {
          return AppBottomNavigationContentInset(
            child: _ErrorView(
              message: state.errorMessage ?? AppStrings.programmesLoadFailed,
              onRetry: _reload,
            ),
          );
        }
        if (state.items.isEmpty) {
          return const AppBottomNavigationContentInset(child: _EmptyView());
        }
        return _ProgramsList(
          items: state.items,
          onOpen: _open,
          onOpenWorkout: _openWorkout,
          onAction: _onAction,
        );
      },
    );
  }

  Future<void> _toggleActive(ProgrammeListItem item) async {
    final controller = ref.read(
      AppProviders.programmeLibraryControllerProvider.notifier,
    );

    if (item.active) {
      await controller.deactivateProgramme(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.programmeDeactivated)),
      );
      return;
    }

    final items =
        ref
            .read(AppProviders.programmeLibraryControllerProvider)
            .asData
            ?.value
            .items ??
        const <ProgrammeListItem>[];
    final existingActive = items
        .where((entry) => entry.active && entry.id != item.id)
        .firstOrNull;
    if (existingActive != null && mounted) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(AppStrings.activateProgramme),
          content: Text(PlanStrings.deactivationWarning(existingActive.name)),
          actions: [
            TextButton(
              onPressed: () => ctx.pop(false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () => ctx.pop(true),
              child: const Text(AppStrings.activateProgramme),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    await controller.activateProgramme(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.programmeActivated)),
    );
  }

  void _showArchiveDialog(ProgrammeListItem item) {
    showDialog<void>(
      context: context,
      builder: (_) => ArchiveItemDialog(
        title: AppStrings.archiveProgrammeConfirm,
        message: '',
        onConfirm: () async {
          await ref
              .read(AppProviders.programmeLibraryControllerProvider.notifier)
              .archiveProgramme(item.id);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.programmeArchived)),
          );
        },
      ),
    );
  }

  void _showDeleteDialog(ProgrammeListItem item) {
    showDialog<void>(
      context: context,
      builder: (_) => DeleteItemDialog(
        title: AppStrings.deleteProgrammeConfirm,
        message: '',
        confirmLabel: AppStrings.deleteProgramme,
        onConfirm: () async {
          await ref
              .read(AppProviders.programmeLibraryControllerProvider.notifier)
              .deleteProgramme(item.id);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.programmeDeleted)),
          );
        },
      ),
    );
  }
}

class _ProgramsList extends ConsumerWidget {
  const _ProgramsList({
    required this.items,
    required this.onOpen,
    required this.onOpenWorkout,
    required this.onAction,
  });

  final List<ProgrammeListItem> items;
  final ValueChanged<ProgrammeListItem> onOpen;
  final void Function(ProgrammeListItem, String) onOpenWorkout;
  final void Function(ProgrammeListItem, PlanProgramAction) onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = items.where((item) => item.active).firstOrNull;
    final others = items.where((item) => !item.active).toList();
    final sync = active == null
        ? null
        : ref
              .watch(AppProviders.programmeSyncProvider(active.id))
              .asData
              ?.value;
    final overview = sync == null
        ? null
        : PlanOverview.build(
            aggregate: sync.aggregate,
            resolution: sync.resolution,
            now: DateTime.now(),
          );
    Widget menuFor(ProgrammeListItem item) => PlanProgramMenu(
      item: item,
      onSelected: (action) => onAction(item, action),
    );

    return ListView(
      key: const ValueKey('plan_programs_list'),
      padding: EdgeInsets.only(
        left: AppSpacing.marginMobile,
        right: AppSpacing.marginMobile,
        top: AppPlanTokens.sectionGap,
        bottom: AppBottomNavigationScope.contentClearance(
          context,
          fallback: AppSpacing.xxl,
        ),
      ),
      children: [
        if (active != null) ...[
          PlanActiveProgrammeCard(
            programme: active,
            overview: overview,
            onTap: () => onOpen(active),
            menu: menuFor(active),
          ),
          if (overview != null && overview.days.isNotEmpty) ...[
            const SizedBox(height: AppPlanTokens.sectionGap),
            PlanWeekDays(
              overview: overview,
              onOpen: (workoutId) => onOpenWorkout(active, workoutId),
            ),
          ],
        ],
        if (others.isNotEmpty) ...[
          if (active != null) const SizedBox(height: AppPlanTokens.sectionGap),
          Semantics(
            header: true,
            child: Text(
              active == null
                  ? AppStrings.programmes
                  : PlanStrings.otherPrograms,
              style: AppTextStyles.titleMd.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
          for (final item in others) ...[
            const SizedBox(height: AppPlanTokens.listGap),
            PlanProgramRow(
              item: item,
              onTap: () => onOpen(item),
              menu: menuFor(item),
            ),
          ],
        ],
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              OutlinedSvgAssets.exclamationCircle,
              width: AppSizing.iconLg,
              height: AppSizing.iconLg,
              colorFilter: ColorFilter.mode(cs.error, BlendMode.srcIn),
            ),
            AppWhiteSpace.hMd,
            Text(
              message,
              style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              AppWhiteSpace.hMd,
              FilledButton(
                onPressed: onRetry,
                child: const Text(AppStrings.retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              OutlinedSvgAssets.clipboardDocumentList,
              width: AppSizing.iconXxl,
              height: AppSizing.iconXxl,
              colorFilter: ColorFilter.mode(
                cs.onSurfaceVariant,
                BlendMode.srcIn,
              ),
            ),
            AppWhiteSpace.hMd,
            Text(
              AppStrings.noProgrammesYet,
              style: AppTextStyles.titleMd.copyWith(color: cs.onSurface),
              textAlign: TextAlign.center,
            ),
            AppWhiteSpace.hSm,
            Text(
              AppStrings.noProgrammesYetHint,
              style: AppTextStyles.bodyMd.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
