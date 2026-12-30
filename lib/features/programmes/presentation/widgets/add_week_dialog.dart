import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Add week" (design: DlgAddWeek). Pops `true` to add.
class AddWeekDialog extends StatelessWidget {
  const AddWeekDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.calendar,
      tone: AppDialogTone.iris,
      title: AppStrings.addWeek,
      message: AppStrings.addWeekContent,
      actions: [
        AppDialogAction(
          label: AppStrings.addWeek,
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
