import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Delete confirmation for a programme or saved workout (design: DlgDelete).
class DeleteItemDialog extends StatelessWidget {
  const DeleteItemDialog({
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
      icon: OutlinedSvgAssets.trash,
      tone: AppDialogTone.ember,
      title: title,
      message: message,
      actions: [
        AppDialogAction(
          label: confirmLabel ?? AppStrings.deleteWorkout,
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
