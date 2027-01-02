import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/domain/programme_calendar_view_data.dart';
import 'package:aedify/features/programmes/presentation/programme_calendar_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/plan_program_actions.dart';
import 'package:aedify/features/programmes/presentation/widgets/plan_widgets.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_calendar_grid.dart';
import 'package:aedify/features/programmes/presentation/widgets/select_day_sheet.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// A programme's calendar: progress tiles, the week × day grid and today's
/// workout (ProgrammeCal.dc.html).
class ProgrammeCalendarScreen extends ConsumerStatefulWidget {
  const ProgrammeCalendarScreen({super.key, required this.programmeId});

  final String programmeId;

  @override
  ConsumerState<ProgrammeCalendarScreen> createState() =>
      _ProgrammeCalendarScreenState();
}

class _ProgrammeCalendarScreenState
    extends ConsumerState<ProgrammeCalendarScreen> {
  Future<void> _reload() => ref
      .read(
        AppProviders.programmeCalendarControllerProvider(
          widget.programmeId,
        ).notifier,
      )
      .reload();

  Future<void> _push(
    String name, [
    Map<String, String> params = const {},
  ]) async {
    await context.pushNamed(name, pathParameters: params);
    if (mounted) await _reload();
  }

  Future<void> _openEditor() =>
      _push(AppRoutes.programmeBuilderEdit().name, {'id': widget.programmeId});

  /// Select day, then the builder at that week and day.
  Future<void> _openWeek(WeekViewData week) async {
    final day = await SelectDaySheet.show(context, week);
    if (day == null || !mounted) return;
    await context.pushNamed(
      AppRoutes.programmeBuilderEdit().name,
      pathParameters: {'id': widget.programmeId},
      extra: (weekNumber: week.weekNumber, dayIndex: day),
    );
    if (mounted) await _reload();
  }

  Future<void> _openWorkout(String workoutId) => _push(
    AppRoutes.programmeWorkoutDetail().name,
    {'programId': widget.programmeId, 'workoutId': workoutId},
  );

  Future<void> _resume() => _push(AppRoutes.workoutRunnerActive().name);

  void _leave() {
    if (mounted) AppPageHeader.goBack(context);
  }

  Future<void> _onAction(
    ProgrammeCalendarViewData data,
    PlanProgramAction action,
  ) async {
    switch (action) {
      case PlanProgramAction.edit:
        await _openEditor();
      case PlanProgramAction.duplicate:
        await context.pushNamed(
          AppRoutes.programmeBuilderDuplicate().name,
          pathParameters: {'id': widget.programmeId},
        );
      case PlanProgramAction.complete:
        final changed = await PlanProgramActions.complete(
          context,
          ref,
          id: widget.programmeId,
        );
        if (changed && mounted) await _reload();
      case PlanProgramAction.repeat:
        final changed = await PlanProgramActions.repeat(
          context,
          ref,
          id: widget.programmeId,
        );
        if (changed) _leave();
      case PlanProgramAction.regenerate:
        await GenerationFlow.openForm(
          context,
          scope: GenerationScope.programme,
          fromProgrammeId: widget.programmeId,
        );
      case PlanProgramAction.generateFresh:
        await GenerationFlow.openForm(
          context,
          scope: GenerationScope.programme,
        );
      case PlanProgramAction.toggleActive:
        final changed = await PlanProgramActions.toggleActive(
          context,
          ref,
          id: widget.programmeId,
          active: data.isActive,
        );
        if (changed && mounted) await _reload();
      case PlanProgramAction.archive:
        PlanProgramActions.archive(
          context,
          ref,
          id: widget.programmeId,
          onDone: _leave,
        );
      case PlanProgramAction.delete:
        PlanProgramActions.delete(
          context,
          ref,
          id: widget.programmeId,
          onDone: _leave,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(
      AppProviders.programmeCalendarControllerProvider(widget.programmeId),
    );
    return asyncState.when(
      loading: () => const _CalendarFrame(child: _CalendarLoading()),
      error: (error, stack) => _CalendarFrame(
        child: ListView(
          children: [
            _CalendarMessage(
              message: AppStrings.programmeCalendarLoadFailed,
              actionLabel: AppStrings.retry,
              onAction: _reload,
            ),
          ],
        ),
      ),
      data: (state) {
        final data = state.viewData;
        if (state.isLoading) {
          return const _CalendarFrame(child: _CalendarLoading());
        }
        if (state.errorMessage != null || data == null) {
          return _CalendarFrame(
            child: ListView(
              children: [
                _CalendarMessage(
                  message:
                      state.errorMessage ??
                      AppStrings.programmeCalendarLoadFailed,
                  actionLabel: AppStrings.retry,
                  onAction: _reload,
                ),
              ],
            ),
          );
        }
        final session = ref
            .watch(AppProviders.activeWorkoutSessionProvider)
            .asData
            ?.value;
        return _CalendarFrame(
          title: data.name,
          trailing: PlanProgramMenu(
            id: widget.programmeId,
            active: data.isActive,
            status: data.status,
            source: data.source,
            filled: true,
            onSelected: (action) => _onAction(data, action),
          ),
          child: RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              key: const ValueKey('programme_calendar_scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(
                left: AppProgrammeCalendarTokens.pagePadding,
                right: AppProgrammeCalendarTokens.pagePadding,
                top: AppSpacing.sm,
                bottom: AppSpacing.xl,
              ),
              children: data.weeks.isEmpty
                  ? [
                      _CalendarMessage(
                        message: AppStrings.noWeeksAdded,
                        supportingText: AppStrings.programmeEmptyScheduleHint,
                        actionLabel: AppStrings.edit,
                        onAction: _openEditor,
                        icon: OutlinedSvgAssets.calendarDays,
                      ),
                    ]
                  : [
                      _KpiRow(data: data),
                      const SizedBox(height: AppProgrammeCalendarTokens.gap),
                      ProgrammeCalendarGrid(
                        data: data,
                        onOpenDay: (day) => _openWorkout(day.workoutId!),
                        onOpenWeek: _openWeek,
                      ),
                      if (data.todayWeekNumber != null) ...[
                        const SizedBox(height: AppProgrammeCalendarTokens.gap),
                        _TodayCard(
                          data: data,
                          programmeId: widget.programmeId,
                          session: session,
                          onOpen: _openWorkout,
                          onResume: _resume,
                        ),
                      ],
                    ],
            ),
          ),
        );
      },
    );
  }
}

/// Page frame: v2 header (back, title, options) above the content.
class _CalendarFrame extends StatelessWidget {
  const _CalendarFrame({
    required this.child,
    this.title = AppStrings.programmeCalendar,
    this.trailing,
  });

  final Widget child;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppProgrammeCalendarTokens.maxContentWidth,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: AppProgrammeCalendarTokens.pagePadding,
                  right: AppProgrammeCalendarTokens.pagePadding,
                  top: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                ),
                child: AppPageHeader(
                  key: const ValueKey('programme_calendar_header'),
                  title: title,
                  titleMaxLines: 2,
                  trailing: trailing,
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Completed / Current / Ends tiles.
class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.data});

  final ProgrammeCalendarViewData data;

  @override
  Widget build(BuildContext context) {
    final training = data.trainingDays.toList();
    final done = training.where((day) => day.isCompleted).length;
    final end = data.endDate;
    final tiles = [
      _Kpi(
        key: const ValueKey('programme_calendar_kpi_completed'),
        label: ProgrammeCalendarStrings.completed,
        value: ProgrammeCalendarStrings.completion(done, training.length),
      ),
      _Kpi(
        key: const ValueKey('programme_calendar_kpi_current'),
        label: ProgrammeCalendarStrings.current,
        value: data.todayWeekNumber == null
            ? ProgrammeCalendarStrings.none
            : ProgrammeCalendarStrings.week(data.todayWeekNumber!),
      ),
      _Kpi(
        key: const ValueKey('programme_calendar_kpi_ends'),
        label: ProgrammeCalendarStrings.ends,
        value: end == null
            ? ProgrammeCalendarStrings.none
            : ProgrammeCalendarStrings.date(end),
      ),
    ];
    if (ProgrammeTextScale.isLarge(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0)
              const SizedBox(height: AppProgrammeCalendarTokens.kpiGap),
            tiles[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: AppProgrammeCalendarTokens.kpiGap),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      container: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppProgrammeCalendarTokens.kpiPadding),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          border: Border.all(color: context.semanticColors.line),
          borderRadius: BorderRadius.circular(
            AppProgrammeCalendarTokens.kpiRadius,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSm.copyWith(
                fontSize: AppFontSizes.xs,
                fontWeight: FontWeight.w400,
                color: cs.onSurfaceVariant,
              ),
            ),
            AppWhiteSpace.hXxs,
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: AppTextStyles.headlineMd.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dark card for today: the workout with Open (or Resume when its session is
/// in progress), or a rest day.
class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.data,
    required this.programmeId,
    required this.session,
    required this.onOpen,
    required this.onResume,
  });

  final ProgrammeCalendarViewData data;
  final String programmeId;
  final WorkoutRunnerSessionViewData? session;
  final ValueChanged<String> onOpen;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final workoutId = data.todayWorkoutId;
    final workout = workoutId == null
        ? null
        : data.trainingDays.where((day) => day.workoutId == workoutId).first;
    final resuming =
        workoutId != null &&
        session?.programId == programmeId &&
        session?.programWorkoutId == workoutId;
    final VoidCallback? onTap = workoutId == null
        ? null
        : resuming
        ? onResume
        : () => onOpen(workoutId);
    final label = ProgrammeCalendarStrings.todayLabel(DateTime.now());
    final title = workout?.title ?? ProgrammeCalendarStrings.restDay;
    final action = resuming
        ? ProgrammeCalendarStrings.resume
        : ProgrammeCalendarStrings.open;
    return Semantics(
      button: onTap != null,
      label: onTap == null ? '$label, $title' : '$label, $title, $action',
      excludeSemantics: true,
      child: Material(
        color: cs.onSurface,
        borderRadius: BorderRadius.circular(
          AppProgrammeCalendarTokens.todayRadius,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('programme_calendar_today'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(
              AppProgrammeCalendarTokens.todayPadding,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: AppTextStyles.labelSm.copyWith(
                          fontWeight: FontWeight.w400,
                          color: cs.surface.withValues(
                            alpha: AppProgrammeCalendarTokens.todayMuted,
                          ),
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      Text(
                        title,
                        style: AppTextStyles.titleMd.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.surface,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null) ...[
                  AppWhiteSpace.wMd,
                  Container(
                    key: const ValueKey('programme_calendar_today_action'),
                    constraints: const BoxConstraints(
                      minHeight: AppProgrammeCalendarTokens.openHeight,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppProgrammeCalendarTokens.openPadding,
                    ),
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: cs.primary,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      action,
                      style: AppTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarLoading extends StatelessWidget {
  const _CalendarLoading();

  @override
  Widget build(BuildContext context) => const Center(
    child: CircularProgressIndicator(semanticsLabel: AppStrings.loading),
  );
}

class _CalendarMessage extends StatelessWidget {
  const _CalendarMessage({
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.supportingText,
    this.icon = OutlinedSvgAssets.exclamationCircle,
  });

  final String message;
  final String? supportingText;
  final String actionLabel;
  final VoidCallback onAction;
  final String icon;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppProgrammeCalendarTokens.pagePadding,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            icon,
            width: AppSizing.iconXxl,
            height: AppSizing.iconXxl,
            colorFilter: ColorFilter.mode(cs.onSurfaceVariant, BlendMode.srcIn),
          ),
          AppWhiteSpace.hMd,
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineMd.copyWith(color: cs.onSurface),
          ),
          if (supportingText != null) ...[
            AppWhiteSpace.hSm,
            Text(
              supportingText!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMd.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          AppWhiteSpace.hMd,
          FilledButton(
            style: AppPillButtons.primary(context),
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
