import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shown when editing the active programme (design: DlgActiveProgram).
/// Pops `true` to keep editing and `false` to leave the builder.
class ActiveProgrammeWarningDialog extends StatelessWidget {
  const ActiveProgrammeWarningDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.exclamationTriangle,
      tone: AppDialogTone.iris,
      title: DialogStrings.activeProgramTitle,
      message: DialogStrings.activeProgramMessage,
      actions: [
        AppDialogAction(
          label: DialogStrings.continueEditing,
          style: AppDialogActionStyle.primary,
          onPressed: () => context.pop(true),
        ),
        AppDialogAction(
          label: AppStrings.cancel,
          onPressed: () => context.pop(false),
        ),
      ],
    );
  }
}
