import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/archive_item_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/delete_item_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(AppStrings.activateProgramme),
          content: Text(PlanStrings.deactivationWarning(existingActive.name)),
          actions: [
            TextButton(
              onPressed: () => ctx.pop(false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () => ctx.pop(true),
              child: const Text(AppStrings.activateProgramme),
            ),
          ],
        ),
      );
      if (confirmed != true) return false;
    }

    await controller.activateProgramme(id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.programmeActivated)),
      );
    }
    return true;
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
        message: '',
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
        message: '',
        confirmLabel: AppStrings.deleteProgramme,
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
