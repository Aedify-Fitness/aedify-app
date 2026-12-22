import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Leaving the programme builder with changes (design: DlgUnsavedProgram).
/// Pops `true` to discard.
class DiscardProgrammeChangesDialog extends StatelessWidget {
  const DiscardProgrammeChangesDialog({super.key, this.isNew = false});

  /// A programme that has never been saved.
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.exclamationTriangle,
      tone: AppDialogTone.ember,
      title: AppStrings.unsavedProgrammeChanges,
      message: isNew
          ? DialogStrings.leaveNewProgramMessage
          : AppStrings.unsavedProgrammeChangesMessage,
      actions: [
        AppDialogAction(
          label: AppStrings.discardProgrammeChanges,
          style: AppDialogActionStyle.destructive,
          onPressed: () => context.pop(true),
        ),
        AppDialogAction(
          label: DialogStrings.keepBuilding,
          onPressed: () => context.pop(false),
        ),
      ],
    );
  }
}
