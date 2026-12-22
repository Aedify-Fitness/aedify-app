import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Ready to publish" (design: DlgPublished). Asks whether a newly published
/// programme should also become the active one.
class PublishProgrammeDialog extends StatelessWidget {
  const PublishProgrammeDialog({
    super.key,
    required this.programmeName,
    this.currentActiveName,
  });

  final String programmeName;

  /// The programme that stops being active if this one is made active.
  final String? currentActiveName;

  /// True to publish and activate, false to publish only, null when
  /// dismissed (nothing is published).
  static Future<bool?> show(
    BuildContext context, {
    required String programmeName,
    String? currentActiveName,
  }) => showDialog<bool>(
    context: context,
    builder: (_) => PublishProgrammeDialog(
      programmeName: programmeName,
      currentActiveName: currentActiveName,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: OutlinedSvgAssets.check,
      title: DialogStrings.readyToPublishTitle,
      message: DialogStrings.readyToPublishMessage(
        programName: programmeName,
        currentActiveName: currentActiveName,
      ),
      actions: [
        AppDialogAction(
          key: const Key('programme_publish_activate'),
          label: DialogStrings.publishAndActivate,
          style: AppDialogActionStyle.primary,
          onPressed: () => context.pop(true),
        ),
        AppDialogAction(
          key: const Key('programme_publish_only'),
          label: DialogStrings.publishOnly,
          onPressed: () => context.pop(false),
        ),
      ],
    );
  }
}
