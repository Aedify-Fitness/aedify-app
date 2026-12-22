import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Delete exercise?" for a custom exercise (design: DlgDeleteExercise).
class DeleteCustomExerciseDialog extends StatelessWidget {
  const DeleteCustomExerciseDialog({super.key, required this.onConfirm});

  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.trash,
      tone: AppDialogTone.ember,
      title: DialogStrings.deleteExerciseTitle,
      message: AppStrings.customExerciseDeleteConfirm,
      actions: [
        AppDialogAction(
          label: AppStrings.customExerciseDelete,
          style: AppDialogActionStyle.destructive,
          onPressed: () {
            onConfirm();
            context.pop();
          },
        ),
        AppDialogAction(
          label: AppStrings.cancel,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
