import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Archive confirmation for a programme or saved workout (design: DlgArchive).
class ArchiveItemDialog extends StatelessWidget {
  const ArchiveItemDialog({
    super.key,
    required this.title,
    required this.message,
    required this.onConfirm,
    this.confirmLabel,
  });

  final String title;
  final String message;
  final VoidCallback onConfirm;
  final String? confirmLabel;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.archiveBox,
      tone: AppDialogTone.iris,
      title: title,
      message: message,
      actions: [
        AppDialogAction(
          label: confirmLabel ?? AppStrings.archiveProgramme,
          style: AppDialogActionStyle.primary,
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
