import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/app/app_restart.dart';
import 'package:aedify/features/ai_infrastructure/application/reference_files_controller.dart';
import 'package:aedify/features/notifications/application/training_reminder_controller.dart';
import 'package:aedify/features/notifications/notification_strings.dart';
import 'package:aedify/features/settings/application/app_data_controller.dart';
import 'package:aedify/features/settings/data/app_data_export_destination.dart';
import 'package:aedify/features/settings/data_settings_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Opens the training reminder switches and shows how many are on.
class TrainingRemindersRow extends ConsumerWidget {
  const TrainingRemindersRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref
        .watch(TrainingReminderProviders.controller)
        .asData
        ?.value
        .settings
        .enabled
        .length;
    return AppGroupRow(
      key: const ValueKey('settings-training-reminders-row'),
      label: NotificationStrings.title,
      value: switch (on) {
        null => null,
        0 => NotificationStrings.allOff,
        _ => NotificationStrings.on(on),
      },
      onTap: () => context.pushNamed(AppRoutes.trainingReminders().name),
    );
  }
}

/// Opens the reference-file switches and shows how many are on.
class ReferenceFilesRow extends ConsumerWidget {
  const ReferenceFilesRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final excluded = ref.watch(ReferenceFilesController.provider).asData?.value;
    final total = ReferenceFile.values.length;
    return AppGroupRow(
      key: const ValueKey('settings-reference-files-row'),
      label: DataSettingsStrings.referenceFiles,
      value: excluded == null
          ? null
          : DataSettingsStrings.referenceFilesOn(
              total - excluded.length,
              total,
            ),
      onTap: () => context.pushNamed(AppRoutes.referenceFiles().name),
    );
  }
}

/// "Export all data": explains the file, then opens the system file picker.
class ExportDataRow extends ConsumerWidget {
  const ExportDataRow({super.key});

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(AppDataController.provider.notifier);
    final confirmed = await AppDialog.confirm(
      context,
      icon: OutlinedSvgAssets.arrowDownTray,
      title: DataSettingsStrings.exportTitle,
      message: DataSettingsStrings.exportMessage,
      confirmLabel: DataSettingsStrings.exportAction,
      confirmKey: const ValueKey('settings-export-confirm'),
    );
    if (!confirmed) return;
    final message = switch (await controller.export()) {
      AppDataExportResult.saved => DataSettingsStrings.exportSaved,
      AppDataExportResult.tooLarge => DataSettingsStrings.exportTooLarge,
      AppDataExportResult.failed => DataSettingsStrings.exportFailed,
      AppDataExportResult.cancelled => null,
    };
    if (message == null || !messenger.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(AppDataController.provider);
    return AppGroupRow(
      key: const ValueKey('settings-export-data'),
      label: DataSettingsStrings.exportData,
      subtitle: activity == AppDataActivity.exporting
          ? DataSettingsStrings.exporting
          : DataSettingsStrings.exportDataHint,
      chevron: false,
      onTap: activity == AppDataActivity.idle
          ? () => _export(context, ref)
          : null,
    );
  }
}

/// "Delete all data": two confirmations, then the app starts from scratch.
class DeleteDataRow extends ConsumerWidget {
  const DeleteDataRow({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(AppDataController.provider.notifier);
    final first = await AppDialog.confirm(
      context,
      icon: OutlinedSvgAssets.trash,
      tone: AppDialogTone.ember,
      title: DataSettingsStrings.deleteTitle,
      message: DataSettingsStrings.deleteMessage,
      confirmLabel: DataSettingsStrings.deleteContinue,
      confirmKey: const ValueKey('settings-delete-continue'),
    );
    if (!first || !context.mounted) return;
    final second = await AppDialog.confirm(
      context,
      icon: OutlinedSvgAssets.trash,
      tone: AppDialogTone.ember,
      title: DataSettingsStrings.deleteFinalTitle,
      message: DataSettingsStrings.deleteFinalMessage,
      confirmLabel: DataSettingsStrings.deleteFinalAction,
      confirmKey: const ValueKey('settings-delete-final'),
      destructive: true,
    );
    if (!second) return;
    final deleted = await controller.deleteAll();
    if (deleted) {
      if (context.mounted) AppRestart.restart(context);
    } else if (messenger.mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text(DataSettingsStrings.deleteFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(AppDataController.provider);
    return AppGroupRow(
      key: const ValueKey('settings-delete-data'),
      label: DataSettingsStrings.deleteData,
      subtitle: activity == AppDataActivity.deleting
          ? DataSettingsStrings.deleting
          : DataSettingsStrings.deleteDataHint,
      chevron: false,
      onTap: activity == AppDataActivity.idle
          ? () => _delete(context, ref)
          : null,
    );
  }
}
