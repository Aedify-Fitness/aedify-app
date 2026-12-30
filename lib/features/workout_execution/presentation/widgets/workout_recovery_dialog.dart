import 'package:aedify/features/workout_execution/domain/workout_recovery_summary.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// What the person chose in [WorkoutRecoveryDialog].
enum WorkoutRecoveryChoice { resume, finish, discard }

/// "Recover your workout?" (design: DlgRecover). Shown once per launch when
/// the app closed during a workout that was not paused on purpose.
class WorkoutRecoveryDialog extends StatelessWidget {
  const WorkoutRecoveryDialog({
    super.key,
    required this.workoutName,
    required this.summary,
  });

  final String workoutName;
  final WorkoutRecoverySummary summary;

  /// Returns null when dismissed (the workout stays on Home to resume).
  static Future<WorkoutRecoveryChoice?> show(
    BuildContext context, {
    required String workoutName,
    required WorkoutRecoverySummary summary,
  }) => showDialog<WorkoutRecoveryChoice>(
    context: context,
    builder: (_) =>
        WorkoutRecoveryDialog(workoutName: workoutName, summary: summary),
  );

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.arrowUturnLeft,
      tone: AppDialogTone.iris,
      title: DialogStrings.recoverWorkoutTitle,
      message: DialogStrings.recoverWorkoutMessage(
        workoutName: workoutName,
        loggedSets: summary.loggedSets,
        minutes: summary.minutes,
      ),
      actions: [
        AppDialogAction(
          key: const Key('workout_recovery_resume'),
          label: AppStrings.resumeWorkout,
          style: AppDialogActionStyle.primary,
          onPressed: () => context.pop(WorkoutRecoveryChoice.resume),
        ),
        if (summary.canFinish)
          AppDialogAction(
            key: const Key('workout_recovery_finish'),
            label: DialogStrings.finishAndSave,
            onPressed: () => context.pop(WorkoutRecoveryChoice.finish),
          ),
        AppDialogAction(
          key: const Key('workout_recovery_discard'),
          label: DialogStrings.discardIt,
          style: AppDialogActionStyle.quiet,
          onPressed: () => context.pop(WorkoutRecoveryChoice.discard),
        ),
      ],
    );
  }
}
