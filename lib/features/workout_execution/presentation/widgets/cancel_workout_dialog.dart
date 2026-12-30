import 'package:aedify/features/workout_execution/presentation/finish_workout_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Cancel workout?" (design: DlgCancelWorkout).
class CancelWorkoutDialog extends StatelessWidget {
  const CancelWorkoutDialog({super.key, required this.onConfirm});

  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.xMark,
      tone: AppDialogTone.ember,
      title: DialogStrings.cancelWorkoutTitle,
      message: AppStrings.cancelWorkoutMessage,
      actions: [
        AppDialogAction(
          label: AppStrings.cancelWorkout,
          style: AppDialogActionStyle.destructive,
          onPressed: () {
            context.pop();
            onConfirm();
          },
        ),
        AppDialogAction(
          label: FinishWorkoutStrings.keepTraining,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
