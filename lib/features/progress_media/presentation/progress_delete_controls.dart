import 'package:aedify/features/progress_media/application/progress_deletion_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_deletion.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum ProgressDeleteScope { item, session, all }

class ProgressDeleteButton extends ConsumerStatefulWidget {
  const ProgressDeleteButton({
    super.key,
    required this.scope,
    this.sessionId,
    this.itemId,
    this.onDeleted,
  });
  final ProgressDeleteScope scope;
  final String? sessionId;
  final String? itemId;
  final ValueChanged<ProgressCleanupStatus>? onDeleted;
  @override
  ConsumerState<ProgressDeleteButton> createState() =>
      _ProgressDeleteButtonState();
}

class _ProgressDeleteButtonState extends ConsumerState<ProgressDeleteButton> {
  bool _busy = false;
  String? _error;
  String get _label => switch (widget.scope) {
    ProgressDeleteScope.item => AppStrings.progressDeleteItem,
    ProgressDeleteScope.session => AppStrings.progressDeleteSession,
    ProgressDeleteScope.all => AppStrings.progressDeleteAll,
  };
  Future<void> _delete() async {
    final scope = widget.scope;
    final sessionId = widget.sessionId;
    final itemId = widget.itemId;
    final label = _label;
    final callback = widget.onDeleted;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ProgressDeleteDialog(scope: scope, confirmLabel: label),
    );
    if (!mounted ||
        confirmed != true ||
        widget.scope != scope ||
        widget.sessionId != sessionId ||
        widget.itemId != itemId) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final controller = ref.read(
        ProgressDeletionProviders.controllerProvider.notifier,
      );
      final result = await switch (scope) {
        ProgressDeleteScope.item => controller.deleteItem(sessionId!, itemId!),
        ProgressDeleteScope.session => controller.deleteSession(sessionId!),
        ProgressDeleteScope.all => controller.deleteAll(),
      };
      if (mounted) {
        setState(() {
          _busy = false;
          _error = result.pending
              ? AppStrings.progressDeletedPending
              : AppStrings.progressDeleted;
        });
      }
      callback?.call(result);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = ProgressDeletionFailure.unavailable.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextButton(
        key: ValueKey(
          'progress_delete_${widget.itemId ?? widget.sessionId ?? 'all'}',
        ),
        onPressed: _busy ? null : _delete,
        style: TextButton.styleFrom(foregroundColor: context.colorScheme.error),
        child: Text(_busy ? AppStrings.progressPhotoWorking : _label),
      ),
      if (_error != null) Semantics(liveRegion: true, child: Text(_error!)),
    ],
  );
}

/// Asks, then deletes. Null when cancelled; throws when deletion fails.
abstract final class ProgressDeleteFlow {
  static Future<ProgressCleanupStatus?> run(
    BuildContext context,
    WidgetRef ref, {
    required ProgressDeleteScope scope,
    String? sessionId,
    String? itemId,
    required String confirmLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) =>
          ProgressDeleteDialog(scope: scope, confirmLabel: confirmLabel),
    );
    if (confirmed != true || !context.mounted) return null;
    final controller = ref.read(
      ProgressDeletionProviders.controllerProvider.notifier,
    );
    return switch (scope) {
      ProgressDeleteScope.item => controller.deleteItem(sessionId!, itemId!),
      ProgressDeleteScope.session => controller.deleteSession(sessionId!),
      ProgressDeleteScope.all => controller.deleteAll(),
    };
  }
}

/// "Delete check-in?" / "Delete all progress media?" (designs:
/// DlgDeleteCheckin, DlgDeleteAllMedia). Deleting everything first needs
/// the "I understand" box ticked. Pops `true` to delete.
class ProgressDeleteDialog extends StatefulWidget {
  const ProgressDeleteDialog({
    super.key,
    required this.scope,
    required this.confirmLabel,
  });

  final ProgressDeleteScope scope;
  final String confirmLabel;

  @override
  State<ProgressDeleteDialog> createState() => _ProgressDeleteDialogState();
}

class _ProgressDeleteDialogState extends State<ProgressDeleteDialog> {
  bool _understood = false;

  bool get _all => widget.scope == ProgressDeleteScope.all;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return AppDialog(
      icon: OutlinedSvgAssets.trash,
      tone: AppDialogTone.ember,
      title: switch (widget.scope) {
        ProgressDeleteScope.item => DialogStrings.deleteMediaTitle,
        ProgressDeleteScope.session => DialogStrings.deleteCheckInTitle,
        ProgressDeleteScope.all => DialogStrings.deleteAllMediaTitle,
      },
      message: switch (widget.scope) {
        ProgressDeleteScope.item => AppStrings.progressDeleteItemConfirm,
        ProgressDeleteScope.session => AppStrings.progressDeleteSessionConfirm,
        ProgressDeleteScope.all => AppStrings.progressDeleteAllConfirm,
      },
      body: _all
          ? Material(
              color: cs.surface,
              borderRadius: BorderRadius.circular(AppDialogTokens.optionRadius),
              clipBehavior: Clip.antiAlias,
              child: CheckboxListTile(
                key: const ValueKey('progress_delete_acknowledge'),
                value: _understood,
                onChanged: (value) =>
                    setState(() => _understood = value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                ),
                title: Text(
                  DialogStrings.deleteAllAcknowledge,
                  style: AppTextStyles.bodySm.copyWith(color: cs.onSurface),
                ),
              ),
            )
          : null,
      actions: [
        AppDialogAction(
          key: const ValueKey('progress_confirm_delete'),
          label: _all ? DialogStrings.deleteEverything : widget.confirmLabel,
          style: AppDialogActionStyle.destructive,
          onPressed: !_all || _understood ? () => context.pop(true) : null,
        ),
        AppDialogAction(
          label: AppStrings.cancel,
          onPressed: () => context.pop(false),
        ),
      ],
    );
  }
}
