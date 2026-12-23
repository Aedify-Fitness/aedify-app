import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/features/progress_media/progress_strings.dart';
import 'package:aedify/features/progress_media/domain/progress_deletion.dart';
import 'package:aedify/features/progress_media/domain/progress_checkins.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_widgets.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_parts.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/features/progress_media/application/progress_gallery_providers.dart';
import 'package:aedify/features/progress_media/application/progress_photo_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/presentation/progress_gallery_components.dart';
import 'package:aedify/features/progress_media/presentation/progress_photo_components.dart';
import 'package:aedify/features/progress_media/presentation/progress_video_panel.dart';
import 'package:aedify/features/progress_media/presentation/progress_delete_controls.dart';
import 'package:aedify/features/progress_media/application/progress_deletion_providers.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProgressSessionScreen extends ConsumerStatefulWidget {
  const ProgressSessionScreen({super.key, required this.sessionId});
  final String sessionId;
  @override
  ConsumerState<ProgressSessionScreen> createState() =>
      _ProgressSessionScreenState();
}

class _ProgressSessionScreenState extends ConsumerState<ProgressSessionScreen> {
  bool _busy = false;
  String? _message;
  String? _selectedId;

  Future<void> _baseline() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final failure = await ref
        .read(ProgressGalleryProviders.actionsProvider)
        .setBaseline(widget.sessionId);
    if (mounted) {
      setState(() {
        _busy = false;
        _message = failure?.message ?? AppStrings.progressBaselineSaved;
      });
    }
  }

  /// Photos in front/back/left/right order, then any video.
  static List<ProgressMediaItem> _media(
    ProgressMediaSessionDetails details,
  ) => [
    for (final pose in ProgressPhotoLabels.poses)
      ...details.items.where(
        (i) =>
            i.file.type == ProgressMediaItemType.photo && i.file.pose == pose,
      ),
    ...details.items.where((i) => i.file.type == ProgressMediaItemType.video),
  ];

  Future<void> _options(
    ProgressMediaSessionDetails details,
    ProgressMediaItem? shown,
  ) async {
    final scope = await AppSheetPanel.show<ProgressDeleteScope>(
      context,
      _SessionOptionsSheet(
        title: ProgressDetailStrings.title(
          ProgressCheckinFormat.dayWithYear(details.session.capturedAt),
        ),
        shown: shown,
      ),
    );
    if (scope == null || !mounted) return;
    final item = scope == ProgressDeleteScope.item;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await ProgressDeleteFlow.run(
        context,
        ref,
        scope: scope,
        sessionId: widget.sessionId,
        itemId: item ? shown?.file.id : null,
        confirmLabel: item
            ? AppStrings.progressDeleteItem
            : AppStrings.progressDeleteSession,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (result != null) {
          _selectedId = null;
          _message = result.pending
              ? AppStrings.progressDeletedPending
              : AppStrings.progressDeleted;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = ProgressDeletionFailure.unavailable.message;
        });
      }
    }
  }

  void _compare() => context.pushNamed(
    AppRoutes.progressCompare().name,
    extra: widget.sessionId,
  );

  @override
  Widget build(BuildContext context) {
    final provider = ProgressGalleryProviders.detailProvider(widget.sessionId);
    final details = ref.watch(provider);
    final loaded = details.asData?.value;
    final media = loaded == null ? const <ProgressMediaItem>[] : _media(loaded);
    final shown =
        media.where((i) => i.file.id == _selectedId).firstOrNull ??
        media.firstOrNull;
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.marginMobile,
              ),
              child: AppPageHeader(
                title: loaded == null
                    ? AppStrings.progressPhotoDetails
                    : ProgressDetailStrings.title(
                        ProgressCheckinFormat.dayWithYear(
                          loaded.session.capturedAt,
                        ),
                      ),
                trailing: loaded == null
                    ? null
                    : ProgressHeaderButton(
                        key: const ValueKey('session_options'),
                        asset: OutlinedSvgAssets.ellipsisHorizontal,
                        tooltip: ProgressDetailStrings.options,
                        onPressed: () {
                          if (!_busy) _options(loaded, shown);
                        },
                      ),
              ),
            ),
            Expanded(
              child: details.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: ProgressGalleryMessage(
                    message: AppErrorStrings.progressMediaUnavailable,
                    retry: () => ref.invalidate(provider),
                  ),
                ),
                data: (details) => details == null
                    ? const _ProgressRemovedSession()
                    : _body(details, media, shown),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    ProgressMediaSessionDetails details,
    List<ProgressMediaItem> media,
    ProgressMediaItem? shown,
  ) {
    final cs = context.colorScheme;
    return SingleChildScrollView(
      key: const ValueKey('session_scroll'),
      padding: const EdgeInsets.only(
        left: AppSpacing.marginMobile,
        right: AppSpacing.marginMobile,
        top: AppCaptureTokens.gap,
        bottom: AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shown != null)
            shown.file.type == ProgressMediaItemType.video
                ? ProgressSavedVideo(key: ValueKey(shown.file.id), item: shown)
                : ProgressSavedImage(key: ValueKey(shown.file.id), item: shown),
          if (media.length > 1) ...[
            const SizedBox(height: AppCaptureTokens.tileGap),
            _ViewSwitcher(
              media: media,
              selected: shown,
              onSelected: (item) => setState(() => _selectedId = item.file.id),
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: AppCaptureTokens.gap),
            Semantics(liveRegion: true, child: Text(_message!)),
          ],
          const SizedBox(height: AppCaptureTokens.gap),
          _ProgressSnapshot(details: details),
          _SessionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      AppStrings.notes,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.body,
                        color: cs.onSurface,
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('session_edit_notes'),
                      onPressed: _busy
                          ? null
                          : () => showDialog<void>(
                              context: context,
                              builder: (_) => _ProgressNotesDialog(
                                initial: details.session.notes ?? '',
                                sessionId: widget.sessionId,
                              ),
                            ),
                      child: const Text(AppStrings.progressEditNotes),
                    ),
                  ],
                ),
                Text(
                  details.session.notes?.trim().isNotEmpty == true
                      ? details.session.notes!
                      : ProgressDetailStrings.noNotes,
                  style: AppTextStyles.bodyMd.copyWith(
                    color: details.session.notes?.trim().isNotEmpty == true
                        ? cs.onSurface
                        : cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const ValueKey('session_compare'),
            style: AppPillButtons.primary(context).copyWith(
              minimumSize: const WidgetStatePropertyAll(
                Size.fromHeight(AppCaptureTokens.saveHeight),
              ),
            ),
            onPressed: _busy ? null : _compare,
            child: const Text(ProgressDetailStrings.compare),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (details.session.isBaseline)
            Text(
              ProgressDetailStrings.isBaseline,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySm.copyWith(
                fontSize: AppFontSizes.sm,
                color: cs.onSurfaceVariant,
              ),
            )
          else
            FilledButton(
              key: const ValueKey('session_baseline'),
              style: AppPillButtons.secondary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size.fromHeight(AppCaptureTokens.saveHeight),
                ),
              ),
              onPressed: _busy ? null : _baseline,
              child: const Text(AppStrings.progressSetBaseline),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppStrings.progressLocal,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySm.copyWith(
              fontSize: AppFontSizes.sm,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Front / Back / Left / Right / Video: which saved media is shown large.
class _ViewSwitcher extends StatelessWidget {
  const _ViewSwitcher({
    required this.media,
    required this.selected,
    required this.onSelected,
  });

  final List<ProgressMediaItem> media;
  final ProgressMediaItem? selected;
  final ValueChanged<ProgressMediaItem> onSelected;

  static String _label(ProgressMediaItem item) =>
      item.file.type == ProgressMediaItemType.video
      ? ProgressStrings.video
      : ProgressPhotoLabels.pose(item.file.pose);

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final item in media)
          Semantics(
            selected: item.file.id == selected?.file.id,
            button: true,
            inMutuallyExclusiveGroup: true,
            child: Material(
              key: ValueKey(
                'session_view_${item.file.type == ProgressMediaItemType.video ? 'video' : item.file.pose.name}',
              ),
              color: item.file.id == selected?.file.id
                  ? cs.onSurface
                  : cs.surfaceContainerLowest,
              shape: StadiumBorder(
                side: item.file.id == selected?.file.id
                    ? BorderSide.none
                    : BorderSide(color: semantic.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onSelected(item),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizing.minTouchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        _label(item),
                        style: AppTextStyles.labelMd.copyWith(
                          color: item.file.id == selected?.file.id
                              ? cs.surface
                              : cs.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Bordered card on the check-in detail page.
class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.colorScheme.surfaceContainerLowest,
      border: Border.all(color: context.semanticColors.line),
      borderRadius: BorderRadius.circular(AppCaptureTokens.cardRadius),
    ),
    child: child,
  );
}

/// Options for one check-in: delete the media shown, or all of it.
class _SessionOptionsSheet extends StatelessWidget {
  const _SessionOptionsSheet({required this.title, required this.shown});

  final String title;
  final ProgressMediaItem? shown;

  @override
  Widget build(BuildContext context) {
    final video = shown?.file.type == ProgressMediaItemType.video;
    return AppSheetPanel(
      title: title,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (shown != null)
              ProgressOptionRow(
                key: const ValueKey('session_delete_item'),
                asset: OutlinedSvgAssets.trash,
                title: video
                    ? ProgressDetailStrings.deleteVideo
                    : ProgressDetailStrings.deletePhoto,
                subtitle: ProgressDetailStrings.deleteMediaHint,
                destructive: true,
                onTap: () => context.pop(ProgressDeleteScope.item),
              ),
            ProgressOptionRow(
              key: const ValueKey('session_delete_checkin'),
              asset: OutlinedSvgAssets.trash,
              title: AppStrings.progressDeleteSession,
              subtitle: ProgressDetailStrings.deleteCheckinHint,
              destructive: true,
              onTap: () => context.pop(ProgressDeleteScope.session),
            ),
          ],
        ),
      ],
    );
  }
}

class ProgressSavedVideo extends StatefulWidget {
  const ProgressSavedVideo({super.key, required this.item});
  final ProgressMediaItem item;
  @override
  State<ProgressSavedVideo> createState() => _ProgressSavedVideoState();
}

class _ProgressSavedVideoState extends State<ProgressSavedVideo> {
  bool _show = false;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ProgressGalleryHeading(AppStrings.progressVideoTitle),
      if (widget.item.file.durationSeconds != null)
        Text(
          AppStrings.progressVideoDuration(widget.item.file.durationSeconds!),
        ),
      if (!_show || !widget.item.isFileAvailable)
        ProgressSavedImage(item: widget.item),
      if (widget.item.isFileAvailable) ...[
        if (_show)
          ProgressSavedVideoPlayer(path: widget.item.file.relativePath)
        else
          OutlinedButton(
            key: ValueKey('saved_video_${widget.item.file.id}'),
            onPressed: () => setState(() => _show = true),
            child: const Text(AppStrings.progressPlayVideo),
          ),
        const Text(AppStrings.progressSavedVideoMuted),
      ],
    ],
  );
}

class _ProgressNotesDialog extends ConsumerStatefulWidget {
  const _ProgressNotesDialog({required this.initial, required this.sessionId});
  final String initial;
  final String sessionId;
  @override
  ConsumerState<_ProgressNotesDialog> createState() =>
      _ProgressNotesDialogState();
}

class _ProgressNotesDialogState extends ConsumerState<_ProgressNotesDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initial,
  );
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await ref
        .read(ProgressGalleryProviders.actionsProvider)
        .updateNotes(widget.sessionId, _text.text);
    if (!mounted) return;
    if (failure == null) {
      context.pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = failure.message;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AppDialog(
      icon: OutlinedSvgAssets.pencilSquare,
      title: AppStrings.progressEditNotes,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('saved_notes'),
            controller: _text,
            enabled: !_busy,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(labelText: AppStrings.notes),
          ),
          if (_error != null) ...[
            AppWhiteSpace.hSm,
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: AppTextStyles.bodySm.copyWith(
                  color: context.colorScheme.error,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        AppDialogAction(
          label: AppStrings.save,
          style: AppDialogActionStyle.primary,
          onPressed: _busy ? null : _save,
        ),
        AppDialogAction(
          label: AppStrings.cancel,
          onPressed: _busy ? null : () => context.pop(),
        ),
      ],
    ),
  );
}

/// "Measurements at check-in": label and value rows; hidden when empty.
class _ProgressSnapshot extends ConsumerWidget {
  const _ProgressSnapshot({required this.details});
  final ProgressMediaSessionDetails details;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = ProgressPhotoProviders.unitsProvider;
    final cs = context.colorScheme;
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => ProgressGalleryMessage(
            message: AppErrorStrings.progressMediaUnavailable,
            retry: () => ref.invalidate(provider),
          ),
          data: (unit) {
            final rows = [
              for (final metric in ProgressCompareMetric.values)
                if (ProgressCheckins.value(details, metric) case final value?)
                  (
                    ProgressCompareLabels.name(metric),
                    ProgressCompareLabels.value(metric, value, unit),
                  ),
            ];
            if (rows.isEmpty) return const SizedBox.shrink();
            final large =
                MediaQuery.textScalerOf(context).scale(AppFontSizes.body) >
                AppFontSizes.body * AppCheckinTokens.largeTextScale;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppCaptureTokens.gap),
              child: _SessionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      ProgressCheckinStrings.measurements,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.body,
                        color: cs.onSurface,
                      ),
                    ),
                    for (final (label, value) in rows)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Flex(
                          direction: large ? Axis.vertical : Axis.horizontal,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (large)
                              Text(
                                label,
                                style: AppTextStyles.bodyMd.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              )
                            else
                              Expanded(
                                child: Text(
                                  label,
                                  style: AppTextStyles.bodyMd.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            if (!large) AppWhiteSpace.wSm,
                            Text(
                              value,
                              style: AppTextStyles.labelMd.copyWith(
                                fontSize: AppFontSizes.body,
                                color: cs.onSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
  }
}

class _ProgressRemovedSession extends ConsumerWidget {
  const _ProgressRemovedSession();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cleanup = ref
        .watch(ProgressDeletionProviders.controllerProvider)
        .asData
        ?.value;
    return ProgressGalleryBody(
      children: [
        const ProgressGalleryHeading(AppStrings.progressSessionUnavailable),
        if (cleanup?.pending == true)
          const Text(AppErrorStrings.progressCleanupPending),
        TextButton(
          onPressed: () => context.pushNamed(AppRoutes.progressStorage().name),
          child: const Text(AppStrings.progressStorage),
        ),
        FilledButton(
          onPressed: () => context.goNamed(AppRoutes.progress().name),
          child: const Text(AppStrings.progressBackToTimeline),
        ),
      ],
    );
  }
}
