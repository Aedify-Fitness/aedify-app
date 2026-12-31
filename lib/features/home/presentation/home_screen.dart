import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/home/application/home_overview.dart';
import 'package:aedify/features/home/application/home_providers.dart';
import 'package:aedify/features/home/home_strings.dart';
import 'package:aedify/features/home/presentation/home_training_signals.dart';
import 'package:aedify/features/home/presentation/widgets/home_hero_surfaces.dart';
import 'package:aedify/features/home/presentation/widgets/home_overview_cards.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_recovery_gate.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/svg_assets_solid.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/app_bottom_navigation_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  int _computeWeekSessionsRemaining(ProgrammeSync sync, int weekNumber) {
    final week = sync.aggregate.weeks.firstWhere(
      (week) => week.weekNumber == weekNumber,
    );
    final weekWorkoutIds = sync.aggregate.workouts
        .where((workout) => workout.programWeekId == week.id)
        .map((workout) => workout.id)
        .toSet();
    final completedInWeek = weekWorkoutIds
        .where(sync.resolution.completedWorkoutIds.contains)
        .length;
    return weekWorkoutIds.length - completedInWeek;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(AppProviders.homeRefreshTriggerProvider);
    final profileState = ref.watch(AppProviders.profileControllerProvider);
    final programmeState = ref.watch(
      AppProviders.programmeLibraryControllerProvider,
    );
    final programmeData = programmeState.asData?.value;
    final programmes = programmeData?.items ?? [];
    final activeProgramme = programmes.cast<ProgrammeListItem?>().firstWhere(
      (programme) => programme?.active == true,
      orElse: () => null,
    );
    final activeSessionAsync = ref.watch(
      AppProviders.activeWorkoutSessionProvider,
    );
    final activeSession = activeSessionAsync.asData?.value;
    final syncAsync = activeProgramme != null
        ? ref.watch(AppProviders.programmeSyncProvider(activeProgramme.id))
        : null;
    final sync = syncAsync?.asData?.value;
    final currentWeek = sync?.resolution.todayFlatIndex != null
        ? (sync!.resolution.todayFlatIndex! ~/ 7) + 1
        : null;
    final sessionsRemaining = sync != null && currentWeek != null
        ? _computeWeekSessionsRemaining(sync, currentWeek)
        : null;
    final todayWorkoutId = sync?.resolution.todayWorkoutId;
    final todayWorkoutName = () {
      if (todayWorkoutId == null || sync == null) return '';
      final workouts = sync.aggregate.workouts.where(
        (workout) => workout.id == todayWorkoutId,
      );
      return workouts.isEmpty
          ? activeProgramme?.name ?? ''
          : workouts.first.name;
    }();
    final exerciseCount = () {
      if (todayWorkoutId == null || sync == null) return 0;
      return sync.aggregate.exercises
          .where((exercise) => exercise.programWorkoutId == todayWorkoutId)
          .length;
    }();
    final durationMinutes = () {
      if (todayWorkoutId == null || sync == null) return 0;
      final workouts = sync.aggregate.workouts.where(
        (workout) => workout.id == todayWorkoutId,
      );
      if (workouts.isEmpty) return 0;
      final templateId = workouts.first.workoutTemplateId;
      if (templateId == null) return 0;
      final templates = sync.aggregate.templates.where(
        (template) => template.id == templateId,
      );
      return templates.isEmpty
          ? 0
          : templates.first.estimatedDurationMinutes ?? 0;
    }();

    String? loadErrorMessage;
    if (programmeState.hasError || programmeData?.errorCode != null) {
      loadErrorMessage =
          programmeData?.errorMessage ?? AppStrings.programmesLoadFailed;
    } else if (activeSessionAsync.hasError) {
      loadErrorMessage = AppStrings.workoutRunnerLoadFailed;
    } else if (syncAsync?.hasError == true) {
      loadErrorMessage = AppStrings.programmesLoadFailed;
    }
    final isWorkoutLoading =
        loadErrorMessage == null &&
        (programmeState.isLoading ||
            programmeData?.isLoading == true ||
            activeSessionAsync.isLoading ||
            syncAsync?.isLoading == true);
    final profile = profileState.asData?.value.profile;
    final displayName = profile?.displayName?.trim() ?? '';
    final historyItems = ref
        .watch(AppProviders.workoutHistoryControllerProvider)
        .asData
        ?.value
        .items;
    final isFirstRun =
        activeSession == null &&
        !isWorkoutLoading &&
        loadErrorMessage == null &&
        activeProgramme == null &&
        historyItems != null &&
        historyItems.isEmpty;
    final totalWeeks = activeProgramme?.weeksTotal ?? 0;
    final weekLabel = currentWeek != null && totalWeeks > 0
        ? AppStrings.weekOf(currentWeek, totalWeeks)
        : null;
    final contentTopInset =
        (AppSizing.homeContentTopOffset - MediaQuery.paddingOf(context).top)
            .clamp(0.0, AppSizing.homeContentTopOffset)
            .toDouble();

    void retry() {
      ref.invalidate(AppProviders.programmeLibraryControllerProvider);
      ref.invalidate(AppProviders.activeWorkoutSessionProvider);
      if (activeProgramme != null) {
        ref.invalidate(AppProviders.programmeSyncProvider(activeProgramme.id));
      }
    }

    final Widget workoutSurface = activeSession != null
        ? HomeOngoingWorkoutHero(session: activeSession)
        : isWorkoutLoading
        ? const HomeLoadingSurface()
        : loadErrorMessage != null
        ? HomeErrorSurface(message: loadErrorMessage, onRetry: retry)
        : activeProgramme == null
        ? HomeNoProgrammeHero(firstRun: isFirstRun)
        : activeProgramme.status == ProgramStatus.completed ||
              (sync?.resolution.isFinished ?? false)
        ? HomeProgrammeFinishedHero(programme: activeProgramme)
        : todayWorkoutId == null
        ? HomeRestDayHero(
            weekLabel: weekLabel,
            startsOn: sync?.resolution.startsOn,
          )
        : HomeScheduledWorkoutHero(
            programmeId: activeProgramme.id,
            programWorkoutId: todayWorkoutId,
            workoutName: todayWorkoutName,
            exerciseCount: exerciseCount,
            durationMinutes: durationMinutes,
            weekLabel: weekLabel,
          );

    final sections = <Widget>[
      _HomeHeader(name: displayName, firstRun: isFirstRun),
      if (!isFirstRun) const HomeStatTiles(),
      KeyedSubtree(
        key: const Key('home_workout_surface'),
        child: workoutSurface,
      ),
      if (isFirstRun) ...[
        _FirstRunChecklist(profileDone: profile != null),
        const HomeFirstRunTiles(),
      ] else ...[
        if (activeProgramme != null && sync != null)
          HomeActiveProgrammeCard(
            programme: activeProgramme,
            sessionsRemaining: sessionsRemaining,
            days: HomeWeekStrip.build(
              aggregate: sync.aggregate,
              resolution: sync.resolution,
              now: DateTime.now(),
            ),
          ),
        const HomePlateauCard(),
        const HomeQuickActions(),
      ],
    ];

    return WorkoutRecoveryGate(
      child: Scaffold(
        backgroundColor: context.colorScheme.surface,
        body: SafeArea(
          bottom: false,
          child: ListView.separated(
            key: const Key('home_scroll_view'),
            padding: EdgeInsets.only(
              top: contentTopInset,
              left: AppSpacing.marginMobile,
              right: AppSpacing.marginMobile,
              bottom: AppBottomNavigationScope.contentClearance(
                context,
                fallback: AppSizing.navBarHeight + AppSpacing.xxl,
              ),
            ),
            itemCount: sections.length,
            separatorBuilder: (_, _) => AppWhiteSpace.hMd,
            itemBuilder: (_, index) => sections[index],
          ),
        ),
      ),
    );
  }
}

/// Reads the baseline check-in only while the first-run checklist is shown.
class _FirstRunChecklist extends ConsumerWidget {
  const _FirstRunChecklist({required this.profileDone});

  final bool profileDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkIn = ref.watch(HomeProviders.hasBaselineCheckInProvider);
    return HomeFirstWeekChecklist(
      profileDone: profileDone,
      programmeDone: false,
      workoutDone: false,
      checkInDone: checkIn.asData?.value ?? false,
      onProfile: () => context.pushNamed(AppRoutes.profile().name),
      onProgramme: () => StatefulNavigationShell.of(context).goBranch(2),
      onWorkout: () => context.pushNamed(AppRoutes.logWorkout().name),
      onCheckIn: () => context.pushNamed(AppRoutes.progressCapture().name),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.name, required this.firstRun});

  final String name;
  final bool firstRun;

  String _greeting() {
    final hour = DateTime.now().hour;
    final greeting = hour >= 5 && hour < 12
        ? AppStrings.goodMorning
        : hour >= 12 && hour < 17
        ? AppStrings.goodAfternoon
        : AppStrings.goodEvening;
    return name.isEmpty ? greeting : '$greeting, $name';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Row(
      key: const Key('home_greeting_header'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    SolidSvgAssets.aedifyMark,
                    width: AppSizing.homeLogoWidth,
                    height: AppSizing.homeLogoHeight,
                    theme: SvgTheme(currentColor: scheme.onSurface),
                    excludeFromSemantics: true,
                  ),
                  AppWhiteSpace.wSm,
                  Flexible(
                    child: Text(
                      firstRun ? HomeStrings.welcome : _greeting(),
                      style: AppTextStyles.bodySm.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              AppWhiteSpace.hXs,
              Text(
                firstRun
                    ? HomeStrings.firstSessionTitle
                    : AppStrings.readyForSession,
                style: AppTextStyles.headlineSm.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        if (!firstRun) ...[
          AppWhiteSpace.wControlGap,
          Semantics(
            button: true,
            label: AppStrings.profile,
            child: Material(
              color: context.semanticColors.surface2,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('home_profile_button'),
                onTap: () => context.pushNamed(AppRoutes.profile().name),
                child: SizedBox(
                  width: AppSizing.homeAvatarSize,
                  height: AppSizing.homeAvatarSize,
                  child: Center(
                    child: SvgPicture.asset(
                      OutlinedSvgAssets.user,
                      width: AppSizing.iconSm,
                      height: AppSizing.iconSm,
                      colorFilter: ColorFilter.mode(
                        scheme.onSurface,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
