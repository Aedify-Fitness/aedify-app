import 'package:aedify/features/progress_media/application/progress_deletion_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_deletion.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/features/progress_media/presentation/progress_delete_controls.dart';
import 'package:aedify/features/progress_media/presentation/progress_gallery_components.dart';
import 'package:aedify/features/progress_media/presentation/progress_photo_components.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How much progress media takes on this device, and Delete all (design
/// `ProgStorage`). Media never leaves the device, so there are no backup
/// or export switches.
class ProgressStorageScreen extends ConsumerStatefulWidget {
  const ProgressStorageScreen({super.key});
  @override
  ConsumerState<ProgressStorageScreen> createState() =>
      _ProgressStorageScreenState();
}

class _ProgressStorageScreenState extends ConsumerState<ProgressStorageScreen> {
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    Future.microtask(_refresh);
  }

  Future<void> _refresh() async {
    if (!mounted || _busy) return;
    setState(() => _busy = true);
    await ref
        .read(ProgressDeletionProviders.controllerProvider.notifier)
        .recover();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _deleteAll() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await ProgressDeleteFlow.run(
        context,
        ref,
        scope: ProgressDeleteScope.all,
        confirmLabel: AppStrings.progressDeleteAll,
      );
      if (mounted) {
        setState(() {
          _busy = false;
          if (result != null) {
            _message = result.pending
                ? AppStrings.progressDeletedPending
                : AppStrings.progressDeleted;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = ProgressDeletionFailure.unavailable.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
            child: AppPageHeader(title: AppStrings.progressStorage),
          ),
          Expanded(
            child: ref
                .watch(ProgressDeletionProviders.controllerProvider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => ProgressGalleryMessage(
                    message: AppErrorStrings.progressCleanupFailed,
                    retry: _refresh,
                  ),
                  data: _body,
                ),
          ),
        ],
      ),
    ),
  );

  Widget _body(ProgressCleanupStatus status) {
    final cs = context.colorScheme;
    final muted = AppTextStyles.bodyMd.copyWith(color: cs.onSurfaceVariant);
    return SingleChildScrollView(
      key: const ValueKey('storage_scroll'),
      padding: const EdgeInsets.only(
        left: AppSpacing.marginMobile,
        right: AppSpacing.marginMobile,
        top: AppCaptureTokens.gap,
        bottom: AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ProgressStorageFormat.size(status.activeBytes),
            key: const ValueKey('storage_total'),
            style: AppTextStyles.headlineLg.copyWith(color: cs.onSurface),
          ),
          Text(ProgressStorageStrings.onDevice, style: muted),
          const SizedBox(height: AppCaptureTokens.gap),
          _StorageCard(
            children: [
              _StorageRow(
                label: ProgressStorageStrings.photos(status.photoCount),
                value: ProgressStorageFormat.size(status.photoBytes),
              ),
              _StorageRow(
                label: ProgressStorageStrings.videos(status.videoCount),
                value: ProgressStorageFormat.size(status.videoBytes),
              ),
              _StorageRow(
                label: ProgressStorageStrings.thumbnails,
                value: ProgressStorageFormat.size(status.otherBytes),
                last: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(ProgressStorageStrings.neverExported, style: muted),
          if (status.pending) ...[
            const SizedBox(height: AppCaptureTokens.gap),
            Text(
              AppErrorStrings.progressCleanupPending,
              style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
            ),
            Text(
              AppStrings.progressPendingSummary(
                status.pendingFiles,
                ProgressStorageFormat.size(status.pendingBytes),
              ),
              style: muted,
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              key: const ValueKey('progress_retry_cleanup'),
              onPressed: _busy ? null : _refresh,
              child: Text(
                _busy
                    ? AppStrings.progressPhotoWorking
                    : AppStrings.progressRetryCleanup,
              ),
            ),
          ],
          if (status.sessionCount > 0) ...[
            const SizedBox(height: AppSpacing.lg),
            _StorageCard(
              children: [
                ProgressOptionRow(
                  key: const ValueKey('progress_delete_all'),
                  asset: OutlinedSvgAssets.trash,
                  title: AppStrings.progressDeleteAll,
                  subtitle: ProgressStorageStrings.deleteAllHint,
                  destructive: true,
                  onTap: _deleteAll,
                ),
              ],
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(liveRegion: true, child: Text(_message!, style: muted)),
          ],
        ],
      ),
    );
  }
}

/// White, hairline-bordered card holding storage rows.
class _StorageCard extends StatelessWidget {
  const _StorageCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: context.colorScheme.surfaceContainerLowest,
      border: Border.all(color: context.semanticColors.line),
      borderRadius: BorderRadius.circular(AppCaptureTokens.cardRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _StorageRow extends StatelessWidget {
  const _StorageRow({
    required this.label,
    required this.value,
    this.last = false,
  });

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppCaptureTokens.rowPadding),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: context.semanticColors.line)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpacing.sm,
        children: [
          Text(
            label,
            style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
          ),
          Text(
            value,
            style: AppTextStyles.labelMd.copyWith(
              fontSize: AppFontSizes.body,
              color: cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
