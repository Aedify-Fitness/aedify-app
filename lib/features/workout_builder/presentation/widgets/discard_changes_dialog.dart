import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Unsaved changes" when leaving the workout builder (design: DlgUnsaved).
class DiscardChangesDialog extends StatelessWidget {
  const DiscardChangesDialog({super.key, required this.onDiscard});

  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.exclamationTriangle,
      tone: AppDialogTone.ember,
      title: AppStrings.unsavedChanges,
      message: AppStrings.unsavedChangesMessage,
      actions: [
        AppDialogAction(
          label: AppStrings.discardChanges,
          style: AppDialogActionStyle.destructive,
          onPressed: () {
            onDiscard();
            context.pop();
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
