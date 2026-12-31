import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/archive_item_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/delete_item_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Activate / deactivate, archive and delete a programme with the Plan tab's
/// confirmations. Shared by the Plan cards and the programme calendar.
abstract final class PlanProgramActions {
  /// Activates (asking first when another programme is active) or
  /// deactivates the programme. Returns true when it changed.
  static Future<bool> toggleActive(
    BuildContext context,
    WidgetRef ref, {
    required String id,
    required bool active,
  }) async {
    final controller = ref.read(
      AppProviders.programmeLibraryControllerProvider.notifier,
    );
    if (active) {
      await controller.deactivateProgramme(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.programmeDeactivated)),
        );
      }
      return true;
    }

    List<ProgrammeListItem> items;
    try {
      items = (await ref.read(
        AppProviders.programmeLibraryControllerProvider.future,
      )).items;
    } on Object {
      items = const [];
    }
    final existingActive = items
        .where((entry) => entry.active && entry.id != id)
        .firstOrNull;
    if (existingActive != null && context.mounted) {
      final confirmed = await AppDialog.confirm(
        context,
        icon: OutlinedSvgAssets.checkCircle,
        title: AppStrings.activateProgramme,
        message: PlanStrings.deactivationWarning(existingActive.name),
        confirmLabel: AppStrings.activateProgramme,
      );
      if (!confirmed) return false;
    }

    await controller.activateProgramme(id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.programmeActivated)),
      );
    }
    return true;
  }

  /// Asks, then marks the programme completed. Returns true when it did.
  static Future<bool> complete(
    BuildContext context,
    WidgetRef ref, {
    required String id,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(
      AppProviders.programmeLibraryControllerProvider.notifier,
    );
    final confirmed = await AppDialog.confirm(
      context,
      icon: OutlinedSvgAssets.checkCircle,
      title: PlanStrings.markCompletedTitle,
      message: PlanStrings.markCompletedMessage,
      confirmLabel: PlanStrings.markCompleted,
    );
    if (!confirmed) return false;
    final done = await controller.markCompleted(id);
    _show(
      messenger,
      done ? PlanStrings.programCompleted : PlanStrings.changeFailed,
    );
    return done;
  }

  /// Schedules a completed programme again from next week. Asks first when
  /// another programme would stop being active. Returns true when it did.
  static Future<bool> repeat(
    BuildContext context,
    WidgetRef ref, {
    required String id,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(
      AppProviders.programmeLibraryControllerProvider.notifier,
    );
    final items =
        ref
            .read(AppProviders.programmeLibraryControllerProvider)
            .asData
            ?.value
            .items ??
        const <ProgrammeListItem>[];
    final other = items
        .where((entry) => entry.active && entry.id != id)
        .firstOrNull;
    if (other != null) {
      final confirmed = await AppDialog.confirm(
        context,
        icon: OutlinedSvgAssets.checkCircle,
        title: PlanStrings.repeatProgram,
        message: PlanStrings.deactivationWarning(other.name),
        confirmLabel: PlanStrings.repeatProgram,
      );
      if (!confirmed) return false;
    }
    final done = await controller.repeatProgramme(id);
    _show(
      messenger,
      done ? PlanStrings.programRepeated : PlanStrings.changeFailed,
    );
    return done;
  }

  static void _show(ScaffoldMessengerState messenger, String message) {
    if (!messenger.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  /// Asks, then archives. [onDone] runs after the programme is archived.
  static void archive(
    BuildContext context,
    WidgetRef ref, {
    required String id,
    VoidCallback? onDone,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => ArchiveItemDialog(
        title: AppStrings.archiveProgrammeConfirm,
        message: DialogStrings.archiveProgramMessage,
        confirmLabel: DialogStrings.archiveProgram,
        onConfirm: () async {
          await ref
              .read(AppProviders.programmeLibraryControllerProvider.notifier)
              .archiveProgramme(id);
          messenger.showSnackBar(
            const SnackBar(content: Text(AppStrings.programmeArchived)),
          );
          onDone?.call();
        },
      ),
    );
  }

  /// Asks, then deletes. [onDone] runs after the programme is deleted.
  static void delete(
    BuildContext context,
    WidgetRef ref, {
    required String id,
    VoidCallback? onDone,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => DeleteItemDialog(
        title: AppStrings.deleteProgrammeConfirm,
        message: DialogStrings.deleteProgramMessage,
        confirmLabel: DialogStrings.deleteProgram,
        onConfirm: () async {
          await ref
              .read(AppProviders.programmeLibraryControllerProvider.notifier)
              .deleteProgramme(id);
          messenger.showSnackBar(
            const SnackBar(content: Text(AppStrings.programmeDeleted)),
          );
          onDone?.call();
        },
      ),
    );
  }
}
