import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/features/home/application/home_overview.dart';
import 'package:aedify/features/home/home_strings.dart';
import 'package:aedify/features/home/presentation/home_bodyweight_dialog.dart';
import 'package:aedify/features/home/presentation/widgets/home_card.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Active programme name, sessions left, and the current week's day strip.
class HomeActiveProgrammeCard extends StatelessWidget {
  const HomeActiveProgrammeCard({
    super.key,
    required this.programme,
    required this.days,
    this.sessionsRemaining,
  });

  final ProgrammeListItem programme;
  final List<HomeWeekDay> days;
  final int? sessionsRemaining;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return HomeCard(
      key: const Key('home_active_programme_panel'),
      onTap: () => context.pushNamed(
        AppRoutes.programmeCalendar().name,
        pathParameters: {'id': programme.id},
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.activeProgramLabel,
                      style: AppTextStyles.labelSm.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    AppWhiteSpace.hXxs,
                    Text(
                      programme.name,
                      style: AppTextStyles.titleMd.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              AppWhiteSpace.wSm,
              Text(
                HomeStrings.sessionsLeft(sessionsRemaining ?? 0),
                style: AppTextStyles.labelSm.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          if (days.isNotEmpty) ...[
            AppWhiteSpace.hRoomy,
            Row(
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) AppWhiteSpace.wSnug,
                  Expanded(child: _WeekDayCell(day: days[i])),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekDayCell extends StatelessWidget {
  const _WeekDayCell({required this.day});

  final HomeWeekDay day;

  String _stateLabel() => switch (day.status) {
    HomeWeekDayStatus.done => HomeStrings.dayDone,
    HomeWeekDayStatus.today => HomeStrings.dayToday,
    HomeWeekDayStatus.planned => HomeStrings.dayPlanned,
    HomeWeekDayStatus.rest => HomeStrings.dayRest,
    HomeWeekDayStatus.restToday =>
      '${HomeStrings.dayToday}, ${HomeStrings.dayRest}',
  };

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    final (Color fill, Color text, Color? dash) = switch (day.status) {
      HomeWeekDayStatus.done => (
        semantic.blueText,
        scheme.surfaceContainerLowest,
        null,
      ),
      HomeWeekDayStatus.today => (scheme.primary, scheme.onPrimary, null),
      HomeWeekDayStatus.planned => (semantic.surface2, scheme.onSurface, null),
      HomeWeekDayStatus.rest => (
        Colors.transparent,
        scheme.onSurfaceVariant,
        semantic.line,
      ),
      HomeWeekDayStatus.restToday => (
        Colors.transparent,
        scheme.primary,
        scheme.primary,
      ),
    };
    Widget circle = Container(
      width: AppSizing.homeWeekDaySize,
      height: AppSizing.homeWeekDaySize,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: Text(
        '${day.date.day}',
        style: AppTextStyles.bodySm.copyWith(
          fontFamily: AppTextStyles.interTight,
          fontWeight: FontWeight.w600,
          color: text,
        ),
      ),
    );
    if (dash != null) {
      circle = CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: dash,
          strokeWidth: AppSizing.divider,
          dashWidth: AppSizing.homeDashLength,
          gapWidth: AppSizing.homeDashGap,
          borderRadius: AppSizing.homeWeekDaySize / 2,
        ),
        child: circle,
      );
    }
    return Semantics(
      label: HomeStrings.daySemantics(
        DateFormat.MMMEd().format(day.date),
        _stateLabel(),
      ),
      child: ExcludeSemantics(
        child: Column(
          children: [
            Text(
              DateFormat.EEEEE().format(day.date),
              style: AppTextStyles.labelXs.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            AppWhiteSpace.hSnug,
            FittedBox(fit: BoxFit.scaleDown, child: circle),
          ],
        ),
      ),
    );
  }
}

/// Four-up quick actions; drops to two columns when text is scaled up.
class HomeQuickActions extends ConsumerWidget {
  const HomeQuickActions({super.key});

  static const int _columns = 4;
  static const int _scaledColumns = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aiEnabled = ref.watch(AppProviders.featureFlagsProvider).aiEnabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Text(
            AppStrings.quickActions,
            style: AppTextStyles.titleMd.copyWith(
              fontFamily: AppTextStyles.interTight,
              color: context.colorScheme.onSurface,
            ),
          ),
        ),
        AppWhiteSpace.hCompact,
        Builder(
          builder: (context) {
            final fontSize = AppTextStyles.labelXs.fontSize!;
            final scaled =
                MediaQuery.textScalerOf(context).scale(fontSize) > fontSize;
            final columns = scaled ? _scaledColumns : _columns;
            final actions = <Widget>[
              _QuickAction(
                key: const Key('home_generate_workout_action'),
                icon: OutlinedSvgAssets.sparkles,
                label: AppStrings.generateWorkout,
                soon: !aiEnabled,
                onTap: aiEnabled
                    ? () => GenerationFlow.openForm(context)
                    : null,
              ),
              _QuickAction(
                key: const Key('home_manual_log_action'),
                icon: OutlinedSvgAssets.plus,
                label: AppStrings.manualLog,
                onTap: () => context.pushNamed(AppRoutes.logWorkout().name),
              ),
              _QuickAction(
                key: const Key('home_log_bodyweight_action'),
                icon: OutlinedSvgAssets.scale,
                label: AppStrings.logBodyweight,
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => const HomeBodyweightDialog(),
                ),
              ),
              _QuickAction(
                key: const Key('home_progress_photo_action'),
                icon: OutlinedSvgAssets.camera,
                label: AppStrings.progressPhoto,
                onTap: () =>
                    context.pushNamed(AppRoutes.progressCapture().name),
              ),
            ];
            return Padding(
              // Leaves room for the "Soon" badge that overhangs the top edge.
              padding: const EdgeInsets.only(
                top: AppSizing.homeSoonBadgeOffset,
              ),
              child: Column(
                key: const Key('home_quick_actions'),
                children: [
                  for (var start = 0; start < actions.length; start += columns)
                    Padding(
                      padding: EdgeInsets.only(
                        top: start == 0 ? AppSpacing.zero : AppSpacing.md,
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = start; i < start + columns; i++) ...[
                              if (i > start) AppWhiteSpace.wSm,
                              Expanded(child: actions[i]),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.soon = false,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final bool soon;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    final enabled = onTap != null;
    final foreground = enabled ? scheme.onSurface : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      enabled: enabled,
      label: soon ? '$label, ${HomeStrings.soon}' : null,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        fit: StackFit.passthrough,
        children: [
          HomeCard(
            radius: AppSizing.homeQuickActionRadius,
            onTap: onTap,
            padding: const EdgeInsets.only(
              top: AppSpacing.roomy,
              bottom: AppSpacing.controlGap,
              left: AppSpacing.xs,
              right: AppSpacing.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: AppSizing.homeQuickActionIconTile,
                  height: AppSizing.homeQuickActionIconTile,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: semantic.surface2,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                  ),
                  child: SvgPicture.asset(
                    icon,
                    width: AppSizing.iconSm,
                    height: AppSizing.iconSm,
                    colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
                  ),
                ),
                AppWhiteSpace.hSm,
                ExcludeSemantics(
                  excluding: soon,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.labelXs.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
          if (soon)
            Positioned(
              top: -AppSizing.homeSoonBadgeOffset,
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: semantic.irisSoft,
                    borderRadius: BorderRadius.circular(AppRadius.snug),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.snug,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Text(
                      HomeStrings.soon,
                      style: AppTextStyles.labelXs.copyWith(
                        color: semantic.iris,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// First-run checklist built only from facts the app already knows.
class HomeFirstWeekChecklist extends StatelessWidget {
  const HomeFirstWeekChecklist({
    super.key,
    required this.profileDone,
    required this.programmeDone,
    required this.workoutDone,
    required this.checkInDone,
    this.onProfile,
    this.onProgramme,
    this.onWorkout,
    this.onCheckIn,
  });

  final VoidCallback? onProfile;
  final VoidCallback? onProgramme;
  final VoidCallback? onWorkout;
  final VoidCallback? onCheckIn;
  final bool profileDone;
  final bool programmeDone;
  final bool workoutDone;
  final bool checkInDone;

  @override
  Widget build(BuildContext context) {
    final items = [
      (HomeStrings.setUpProfile, profileDone, onProfile),
      (HomeStrings.chooseProgram, programmeDone, onProgramme),
      (HomeStrings.logFirstWorkout, workoutDone, onWorkout),
      (HomeStrings.baselineCheckIn, checkInDone, onCheckIn),
    ];
    return HomeCard(
      key: const Key('home_first_week_checklist'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            HomeStrings.firstWeek,
            style: AppTextStyles.labelMd.copyWith(
              color: context.colorScheme.onSurface,
            ),
          ),
          for (final (label, done, onTap) in items) ...[
            AppWhiteSpace.hXs,
            _ChecklistRow(label: label, done: done, onTap: done ? null : onTap),
          ],
        ],
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.label, required this.done, this.onTap});

  final String label;
  final bool done;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    return Semantics(
      button: onTap != null,
      label:
          '$label, ${done ? HomeStrings.completed : HomeStrings.notCompleted}',
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.input),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizing.minTouchTarget,
            ),
            child: Row(
              children: [
                Container(
                  width: AppSizing.homeChecklistMarkSize,
                  height: AppSizing.homeChecklistMarkSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? semantic.blueText : Colors.transparent,
                    shape: BoxShape.circle,
                    border: done
                        ? null
                        : Border.all(
                            color: semantic.line,
                            width: AppSizing.homeChecklistMarkBorder,
                          ),
                  ),
                  child: done
                      ? SvgPicture.asset(
                          OutlinedSvgAssets.check,
                          width: AppSizing.iconXs,
                          height: AppSizing.iconXs,
                          colorFilter: ColorFilter.mode(
                            scheme.surfaceContainerLowest,
                            BlendMode.srcIn,
                          ),
                        )
                      : null,
                ),
                AppWhiteSpace.wControlGap,
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodyMd.copyWith(
                      color: done ? scheme.onSurfaceVariant : scheme.onSurface,
                    ),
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

/// Dashed placeholder tiles shown before any training data exists.
class HomeFirstRunTiles extends StatelessWidget {
  const HomeFirstRunTiles({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeTilePair(
      first: _PlaceholderTile(
        key: Key('home_streak_tile'),
        label: HomeStrings.dayStreak,
        value: '0',
        hint: HomeStrings.streakStartsWith,
      ),
      second: _PlaceholderTile(
        label: HomeStrings.records,
        value: AppStrings.onboardingReviewEmptyValue,
        hint: HomeStrings.recordsHint,
      ),
    );
  }
}

class _PlaceholderTile extends StatelessWidget {
  const _PlaceholderTile({
    super.key,
    required this.label,
    required this.value,
    required this.hint,
  });

  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final muted = context.colorScheme.onSurfaceVariant;
    return HomeCard(
      dashed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.labelSm.copyWith(
              color: muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          AppWhiteSpace.hSnug,
          Text(value, style: AppTextStyles.displayStat.copyWith(color: muted)),
          AppWhiteSpace.hSnug,
          Text(hint, style: AppTextStyles.labelSm.copyWith(color: muted)),
        ],
      ),
    );
  }
}
