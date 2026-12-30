import 'dart:async';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/workout_execution/application/workout_recovery_providers.dart';
import 'package:aedify/features/workout_execution/domain/workout_recovery_launch.dart';
import 'package:aedify/features/workout_execution/domain/workout_recovery_summary.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/cancel_workout_dialog.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_recovery_dialog.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Wraps Home and, once per app launch, offers to recover a workout that was
/// still in progress when the app closed. Workouts paused on purpose are
/// skipped: Home's Resume card covers them.
class WorkoutRecoveryGate extends ConsumerStatefulWidget {
  const WorkoutRecoveryGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<WorkoutRecoveryGate> createState() =>
      _WorkoutRecoveryGateState();
}

class _WorkoutRecoveryGateState extends ConsumerState<WorkoutRecoveryGate> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(
      AppProviders.activeWorkoutSessionProvider,
      (_, next) => _onSession(next),
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;

  void _onSession(AsyncValue<WorkoutRunnerSessionViewData?> value) {
    if (!value.hasValue || value.isLoading) return;
    if (ref.read(WorkoutRecoveryProviders.promptCheckedProvider)) return;
    // The first answer of the launch decides; later sessions never prompt.
    ref
        .read(WorkoutRecoveryProviders.promptCheckedProvider.notifier)
        .markChecked();
    final session = value.value;
    if (session == null) return;
    // Wait for the first frame so the dialog has a navigator to open on.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_maybePrompt(session));
    });
  }

  Future<void> _maybePrompt(WorkoutRunnerSessionViewData session) async {
    final marker = ref.read(WorkoutRecoveryProviders.pauseMarkerProvider);
    if (await marker.wasPaused(session.sessionId)) return;
    if (!mounted) return;
    final summary = WorkoutRecoverySummary.of(session);
    final choice = await WorkoutRecoveryDialog.show(
      context,
      workoutName: session.name,
      summary: summary,
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case WorkoutRecoveryChoice.resume:
        unawaited(
          context.pushNamed(
            AppRoutes.workoutRunnerActive().name,
            extra: session.sessionId,
          ),
        );
      case WorkoutRecoveryChoice.finish:
        unawaited(
          context.pushNamed(
            AppRoutes.workoutRunnerActive().name,
            extra: WorkoutRecoveryLaunch(
              sessionId: session.sessionId,
              durationSeconds: summary.elapsedSeconds,
            ),
          ),
        );
      case WorkoutRecoveryChoice.discard:
        await _confirmDiscard(session);
    }
  }

  Future<void> _confirmDiscard(WorkoutRunnerSessionViewData session) async {
    var confirmed = false;
    await showDialog<void>(
      context: context,
      builder: (_) => CancelWorkoutDialog(onConfirm: () => confirmed = true),
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(AppProviders.abandonWorkoutSessionUseCaseProvider)
          .abandon(session.sessionId);
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text(AppStrings.workoutRunnerSaveFailed)),
        );
      }
      return;
    }
    if (!mounted) return;
    ref.invalidate(AppProviders.activeWorkoutSessionProvider);
    messenger.showSnackBar(
      const SnackBar(content: Text(AppStrings.workoutCancelled)),
    );
  }
}
