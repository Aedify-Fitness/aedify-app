import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/features/home/home_strings.dart';
import 'package:aedify/features/home/presentation/widgets/home_card.dart';
import 'package:aedify/features/programmes/application/programme_library_controller.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/workout_source_label.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/shared/components/app_empty_state.dart';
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
import 'package:intl/intl.dart';

/// Ink hero card: the one high-contrast surface on Home.
class HomeHeroCard extends StatelessWidget {
  const HomeHeroCard({
    super.key,
    required this.eyebrow,
    required this.children,
    this.pill,
    this.padding = AppSpacing.heroPadding,
  });

  final String eyebrow;
  final String? pill;
  final List<Widget> children;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final muted = semantic.onHero.withValues(
      alpha: AppSizing.homeHeroMutedOpacity,
    );
    return Material(
      color: semantic.hero,
      borderRadius: BorderRadius.circular(AppRadius.sheet),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    eyebrow.toUpperCase(),
                    style: AppTextStyles.overline.copyWith(color: muted),
                  ),
                ),
                if (pill != null) HomePill(label: pill!),
              ],
            ),
            AppWhiteSpace.hMd,
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Accent status pill, e.g. "Week 3 of 8".
class HomePill extends StatelessWidget {
  const HomePill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: context.colorScheme.primary,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.compact,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSm.copyWith(
            color: context.colorScheme.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _HeroTitle extends StatelessWidget {
  const _HeroTitle({required this.title, this.subtitle, this.style});

  final String title;
  final String? subtitle;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final onHero = context.semanticColors.onHero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: (style ?? AppTextStyles.headlineLgMobile).copyWith(
            color: onHero,
          ),
        ),
        if (subtitle != null) ...[
          AppWhiteSpace.hXs,
          Text(
            subtitle!,
            style: AppTextStyles.bodyMd.copyWith(
              color: onHero.withValues(alpha: AppSizing.homeHeroMutedOpacity),
            ),
          ),
        ],
      ],
    );
  }
}

class _HeroPrimaryButton extends StatelessWidget {
  const _HeroPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final String? icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(AppSizing.actionHeight),
      shape: const StadiumBorder(),
      textStyle: AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.md),
    );
    if (icon == null) {
      return FilledButton(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      style: style,
      icon: SvgPicture.asset(
        icon!,
        width: AppSizing.iconS,
        height: AppSizing.iconS,
        colorFilter: ColorFilter.mode(
          context.colorScheme.onPrimary,
          BlendMode.srcIn,
        ),
      ),
      label: Text(label),
    );
  }
}

class _HeroOutlineButton extends StatelessWidget {
  const _HeroOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = AppSizing.actionHeight,
  });

  final String label;
  final VoidCallback onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final onHero = context.semanticColors.onHero;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: Size(AppSizing.minTouchTarget, height),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizing.homeHeroButtonPadding,
        ),
        foregroundColor: onHero,
        side: BorderSide(color: onHero),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.labelMd,
      ),
      child: Text(label),
    );
  }
}

class HomeScheduledWorkoutHero extends StatelessWidget {
  const HomeScheduledWorkoutHero({
    super.key,
    required this.programmeId,
    required this.programWorkoutId,
    required this.workoutName,
    required this.exerciseCount,
    required this.durationMinutes,
    this.weekLabel,
  });

  final String programmeId;
  final String programWorkoutId;
  final String workoutName;
  final int exerciseCount;
  final int durationMinutes;
  final String? weekLabel;

  @override
  Widget build(BuildContext context) {
    final params = {'programId': programmeId, 'workoutId': programWorkoutId};
    return HomeHeroCard(
      key: const Key('home_scheduled_workout_panel'),
      eyebrow: AppStrings.scheduledToday,
      pill: weekLabel,
      children: [
        _HeroTitle(
          title: workoutName,
          subtitle: HomeStrings.workoutMeta(exerciseCount, durationMinutes),
        ),
        AppWhiteSpace.hMd,
        Row(
          children: [
            Expanded(
              child: _HeroPrimaryButton(
                key: const Key('home_start_workout_button'),
                label: AppStrings.startWorkout,
                icon: OutlinedSvgAssets.play,
                onPressed: () => context.pushNamed(
                  AppRoutes.workoutRunnerProgramWorkout().name,
                  pathParameters: params,
                ),
              ),
            ),
            AppWhiteSpace.wCompact,
            _HeroOutlineButton(
              key: const Key('home_view_workout_details_button'),
              label: HomeStrings.details,
              onPressed: () => context.pushNamed(
                AppRoutes.programmeWorkoutDetail().name,
                pathParameters: params,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class HomeRestDayHero extends StatelessWidget {
  const HomeRestDayHero({super.key, this.weekLabel, this.startsOn});

  final String? weekLabel;

  /// Set while the active programme has not begun.
  final DateTime? startsOn;

  @override
  Widget build(BuildContext context) {
    return HomeHeroCard(
      key: const Key('home_no_workout_panel'),
      eyebrow: AppStrings.rest,
      pill: weekLabel,
      children: [
        _HeroTitle(
          title: AppStrings.noWorkoutToday,
          subtitle: startsOn == null
              ? AppStrings.noWorkoutTodayMessage
              : HomeStrings.startsOn(DateFormat.MMMMEEEEd().format(startsOn!)),
        ),
      ],
    );
  }
}

/// The active programme is finished: repeat it, pick another, or close the
/// options, which leaves no active programme.
class HomeProgrammeFinishedHero extends ConsumerStatefulWidget {
  const HomeProgrammeFinishedHero({super.key, required this.programme});

  final ProgrammeListItem programme;

  @override
  ConsumerState<HomeProgrammeFinishedHero> createState() =>
      _HomeProgrammeFinishedHeroState();
}

class _HomeProgrammeFinishedHeroState
    extends ConsumerState<HomeProgrammeFinishedHero> {
  bool _busy = false;

  Future<bool> _run(
    Future<bool> Function(ProgrammeLibraryController controller) action, {
    String? done,
  }) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await action(
      ref.read(AppProviders.programmeLibraryControllerProvider.notifier),
    );
    if (mounted) setState(() => _busy = false);
    final message = ok ? done : PlanStrings.changeFailed;
    if (message != null && messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
    return ok;
  }

  Future<void> _chooseAnother() async {
    final shell = StatefulNavigationShell.of(context);
    if (await _run((c) => c.dismissCompletion(widget.programme.id))) {
      shell.goBranch(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiEnabled = ref.watch(AppProviders.featureFlagsProvider).aiEnabled;
    return HomeHeroCard(
      key: const Key('home_programme_finished_panel'),
      eyebrow: HomeStrings.programFinished,
      children: [
        _HeroTitle(
          title: HomeStrings.finishedTitle(widget.programme.name),
          subtitle: HomeStrings.finishedMessage,
          style: AppTextStyles.headlineXs,
        ),
        AppWhiteSpace.hMd,
        _HeroPrimaryButton(
          key: const Key('home_repeat_programme_button'),
          label: HomeStrings.repeatProgram,
          onPressed: () => _run(
            (c) => c.repeatProgramme(widget.programme.id),
            done: PlanStrings.programRepeated,
          ),
        ),
        AppWhiteSpace.hControlGap,
        Wrap(
          spacing: AppSpacing.controlGap,
          runSpacing: AppSpacing.sm,
          children: [
            _HeroOutlineButton(
              key: const Key('home_choose_programme_button'),
              label: HomeStrings.chooseAnother,
              height: AppSizing.homeHeroSecondaryHeight,
              onPressed: _chooseAnother,
            ),
            if (aiEnabled) ...[
              if (WorkoutSourceLabel.isAiGenerated(widget.programme.source))
                _HeroOutlineButton(
                  key: const Key('home_regenerate_programme_button'),
                  label: AiGenerationStrings.regenerateWithMaxes,
                  height: AppSizing.homeHeroSecondaryHeight,
                  onPressed: () => GenerationFlow.openForm(
                    context,
                    scope: GenerationScope.programme,
                    fromProgrammeId: widget.programme.id,
                  ),
                ),
              _HeroOutlineButton(
                key: const Key('home_generate_programme_button'),
                label: AiGenerationStrings.generateFresh,
                height: AppSizing.homeHeroSecondaryHeight,
                onPressed: () => GenerationFlow.openForm(
                  context,
                  scope: GenerationScope.programme,
                ),
              ),
            ],
            _HeroOutlineButton(
              key: const Key('home_dismiss_completion_button'),
              label: HomeStrings.notNow,
              height: AppSizing.homeHeroSecondaryHeight,
              onPressed: () =>
                  _run((c) => c.dismissCompletion(widget.programme.id)),
            ),
          ],
        ),
      ],
    );
  }
}

/// No active programme. First-run users get the "Start here" framing; people
/// with history get the plain "No active programme" state.
class HomeNoProgrammeHero extends StatelessWidget {
  const HomeNoProgrammeHero({super.key, required this.firstRun});

  final bool firstRun;

  @override
  Widget build(BuildContext context) {
    return HomeHeroCard(
      key: const Key('home_no_programme_panel'),
      eyebrow: firstRun ? HomeStrings.startHere : AppStrings.scheduledToday,
      padding: firstRun
          ? AppSizing.homeFirstRunHeroPadding
          : AppSpacing.heroPadding,
      children: [
        _HeroTitle(
          title: firstRun
              ? HomeStrings.pickHowToTrain
              : AppStrings.noActiveProgramme,
          subtitle: firstRun ? null : AppStrings.noActiveProgrammeHint,
          style: AppTextStyles.headlineXs,
        ),
        AppWhiteSpace.hMd,
        _HeroPrimaryButton(
          key: const Key('home_browse_programmes_button'),
          label: firstRun
              ? HomeStrings.buildProgram
              : AppStrings.browseProgrammes,
          onPressed: () => StatefulNavigationShell.of(context).goBranch(2),
        ),
        AppWhiteSpace.hControlGap,
        _HeroOutlineButton(
          key: const Key('home_just_log_workout_button'),
          label: HomeStrings.justLogWorkout,
          height: AppSizing.homeHeroSecondaryHeight,
          onPressed: () => context.pushNamed(AppRoutes.logWorkout().name),
        ),
      ],
    );
  }
}

class HomeOngoingWorkoutHero extends ConsumerWidget {
  const HomeOngoingWorkoutHero({super.key, required this.session});

  final WorkoutRunnerSessionViewData session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completedSets = session.exercises.fold<int>(
      0,
      (sum, exercise) =>
          sum + exercise.sets.where((set) => set.completed).length,
    );
    final totalSets = session.exercises.fold<int>(
      0,
      (sum, exercise) => sum + exercise.sets.length,
    );
    final elapsedMinutes = (session.durationSeconds ?? 0) ~/ 60;
    final progress = totalSets == 0 ? 0.0 : completedSets / totalSets;
    final onHero = context.semanticColors.onHero;

    return HomeHeroCard(
      key: const Key('home_resume_workout_panel'),
      eyebrow: AppStrings.workoutInProgress,
      children: [
        _HeroTitle(
          title: session.name,
          subtitle:
              '$completedSets/$totalSets ${AppStrings.setsCompleted} · '
              '$elapsedMinutes ${AppStrings.durationUnit}',
        ),
        AppWhiteSpace.hControlGap,
        LinearProgressIndicator(
          value: progress,
          minHeight: AppSizing.homeStreakSegmentHeight,
          color: context.colorScheme.primary,
          backgroundColor: onHero.withValues(
            alpha: AppSizing.homeHeroTrackOpacity,
          ),
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        AppWhiteSpace.hMd,
        _HeroPrimaryButton(
          key: const Key('home_resume_workout_button'),
          label: AppStrings.resumeWorkout,
          icon: OutlinedSvgAssets.play,
          onPressed: () =>
              context.pushNamed(AppRoutes.workoutRunnerActive().name),
        ),
        AppWhiteSpace.hXs,
        TextButton(
          onPressed: () => _discardWorkout(context, ref),
          style: TextButton.styleFrom(
            foregroundColor: onHero.withValues(
              alpha: AppSizing.homeHeroMutedOpacity,
            ),
          ),
          child: const Text(AppStrings.discardWorkout),
        ),
      ],
    );
  }

  Future<void> _discardWorkout(BuildContext context, WidgetRef ref) async {
    final abandonUseCase = ref.read(
      AppProviders.abandonWorkoutSessionUseCaseProvider,
    );
    await abandonUseCase.abandon(session.sessionId);
    ref.invalidate(AppProviders.activeWorkoutSessionProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.workoutCancelled)));
  }
}

class HomeLoadingSurface extends StatelessWidget {
  const HomeLoadingSurface({super.key});

  @override
  Widget build(BuildContext context) {
    return HomeCard(
      child: SizedBox(
        height: AppSizing.emptyStateHeight,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: context.colorScheme.primary),
              AppWhiteSpace.hMd,
              Text(
                AppStrings.loadingProgrammes,
                style: AppTextStyles.bodyMd.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeErrorSurface extends StatelessWidget {
  const HomeErrorSurface({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return HomeCard(
      child: AppEmptyState(
        iconAsset: OutlinedSvgAssets.exclamationTriangle,
        title: message,
        actionLabel: AppStrings.retry,
        onAction: onRetry,
      ),
    );
  }
}
