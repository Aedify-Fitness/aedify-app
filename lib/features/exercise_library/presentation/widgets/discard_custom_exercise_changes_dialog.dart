import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Leaving the custom exercise editor with edits (design: DlgDiscardExercise).
/// Pops `true` after [onDiscard].
class DiscardCustomExerciseChangesDialog extends StatelessWidget {
  const DiscardCustomExerciseChangesDialog({
    super.key,
    required this.onDiscard,
  });

  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.exclamationTriangle,
      tone: AppDialogTone.ember,
      title: AppStrings.customExerciseUnsavedChanges,
      message: AppStrings.customExerciseUnsavedChangesMessage,
      actions: [
        AppDialogAction(
          label: AppStrings.customExerciseDiscard,
          style: AppDialogActionStyle.destructive,
          onPressed: () {
            onDiscard();
            context.pop(true);
          },
        ),
        AppDialogAction(
          label: DialogStrings.keepEditing,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
