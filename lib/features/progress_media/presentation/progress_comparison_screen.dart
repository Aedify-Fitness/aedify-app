import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_widgets.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_parts.dart';
import 'package:aedify/features/progress_media/presentation/progress_before_after.dart';
import 'package:aedify/features/progress_media/domain/progress_checkins.dart';
import 'package:aedify/features/progress_media/application/progress_photo_providers.dart';
import 'package:aedify/features/progress_media/application/progress_gallery_providers.dart';
import 'package:aedify/features/progress_media/application/progress_media_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_gallery.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/presentation/progress_gallery_components.dart';
import 'package:aedify/features/progress_media/presentation/progress_photo_components.dart';
import 'package:aedify/features/progress_media/presentation/progress_session_screen.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProgressComparisonScreen extends ConsumerStatefulWidget {
  /// [focusSessionId] (from a check-in's Compare) starts on "Any two":
  /// the baseline against that check-in.
  const ProgressComparisonScreen({super.key, this.focusSessionId});

  final String? focusSessionId;

  @override
  ConsumerState<ProgressComparisonScreen> createState() =>
      _ProgressComparisonScreenState();
}

class _ProgressComparisonScreenState
    extends ConsumerState<ProgressComparisonScreen> {
  late ProgressComparisonMode _mode = widget.focusSessionId == null
      ? ProgressComparisonMode.baselineLatest
      : ProgressComparisonMode.anyTwo;
  String? _first;
  String? _second;
  bool _focused = false;

  /// Applies [ProgressComparisonScreen.focusSessionId] once the timeline
  /// is known: baseline (or the oldest) before it, or it before the latest
  /// when it is the baseline.
  void _focus(List<ProgressMediaSession> sessions) {
    if (_focused) return;
    _focused = true;
    final focus = widget.focusSessionId;
    if (focus == null || !sessions.any((s) => s.id == focus)) return;
    final baseline =
        sessions.where((s) => s.isBaseline).firstOrNull?.id ?? sessions.last.id;
    if (focus == baseline) {
      _first = focus;
      _second = sessions.first.id == focus ? sessions[1].id : sessions.first.id;
    } else {
      _first = baseline;
      _second = focus;
    }
  }

  static const _modes = ProgressComparisonMode.values;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
            child: AppPageHeader(title: AppStrings.progressCompare),
          ),
          Expanded(
            child: ref
                .watch(ProgressMediaProviders.timelineProvider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: ProgressGalleryMessage(
                      message: AppErrorStrings.progressMediaUnavailable,
                      retry: () => ref.invalidate(
                        ProgressMediaProviders.timelineProvider,
                      ),
                    ),
                  ),
                  data: (sessions) {
                    if (sessions.length < 2) {
                      return const ProgressGalleryMessage(
                        message: AppStrings.progressCompareNeedsTwo,
                      );
                    }
                    _focus(sessions);
                    final first = sessions.any((s) => s.id == _first)
                        ? _first
                        : sessions[1].id;
                    final second = sessions.any((s) => s.id == _second)
                        ? _second
                        : sessions.first.id;
                    final pair = ProgressComparisonPolicy.select(
                      sessions,
                      _mode,
                      first: first,
                      second: second,
                    );
                    return SingleChildScrollView(
                      key: const ValueKey('compare_scroll'),
                      padding: const EdgeInsets.only(
                        left: AppSpacing.marginMobile,
                        right: AppSpacing.marginMobile,
                        top: AppCaptureTokens.gap,
                        bottom: AppSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppSegmentedTabs(
                            keyPrefix: 'compare_mode',
                            labels: const [
                              AppStrings.progressBaselineLatest,
                              ProgressDetailStrings.previous,
                              ProgressDetailStrings.anyTwo,
                            ],
                            selectedIndex: _modes.indexOf(_mode),
                            onSelected: (index) =>
                                setState(() => _mode = _modes[index]),
                          ),
                          if (_mode == ProgressComparisonMode.anyTwo) ...[
                            const SizedBox(height: AppCaptureTokens.gap),
                            _ProgressSessionSelector(
                              key: ValueKey('first_$first'),
                              label: ProgressDetailStrings.before,
                              value: first!,
                              sessions: sessions,
                              onChanged: (v) => setState(() => _first = v),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _ProgressSessionSelector(
                              key: ValueKey('second_$second'),
                              label: ProgressDetailStrings.after,
                              value: second!,
                              sessions: sessions,
                              onChanged: (v) => setState(() => _second = v),
                            ),
                          ],
                          const SizedBox(height: AppCaptureTokens.gap),
                          if (pair == null)
                            const ProgressGalleryMessage(
                              message: AppStrings.progressNoPair,
                            )
                          else
                            _ProgressComparedMedia(
                              key: ValueKey(pair),
                              first: pair.first,
                              second: pair.second,
                            ),
                        ],
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    ),
  );
}

class _ProgressSessionSelector extends StatelessWidget {
  const _ProgressSessionSelector({
    super.key,
    required this.label,
    required this.value,
    required this.sessions,
    required this.onChanged,
  });
  final String label;
  final String value;
  final List<ProgressMediaSession> sessions;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final session in sessions)
        DropdownMenuItem(
          value: session.id,
          child: Text(
            ProgressGalleryLabels.session(session),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: onChanged,
  );
}

class _ProgressComparedMedia extends ConsumerStatefulWidget {
  const _ProgressComparedMedia({
    super.key,
    required this.first,
    required this.second,
  });
  final String first;
  final String second;

  @override
  ConsumerState<_ProgressComparedMedia> createState() =>
      _ProgressComparedMediaState();
}

class _ProgressComparedMediaState
    extends ConsumerState<_ProgressComparedMedia> {
  ProgressMediaPose? _pose;

  @override
  Widget build(BuildContext context) {
    final first = widget.first;
    final second = widget.second;
    final a = ref.watch(ProgressGalleryProviders.detailProvider(first));
    final b = ref.watch(ProgressGalleryProviders.detailProvider(second));
    final units = ref.watch(ProgressPhotoProviders.unitsProvider).asData?.value;
    if (a.isLoading || b.isLoading || units == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (a.hasError || b.hasError) {
      return ProgressGalleryMessage(
        message: AppErrorStrings.progressMediaUnavailable,
        retry: () {
          ref.invalidate(ProgressGalleryProviders.detailProvider(first));
          ref.invalidate(ProgressGalleryProviders.detailProvider(second));
        },
      );
    }
    final firstDetails = a.asData?.value;
    final secondDetails = b.asData?.value;
    if (firstDetails == null || secondDetails == null) {
      return const ProgressGalleryMessage(
        message: AppErrorStrings.progressSavedMissing,
      );
    }
    final pairs = ProgressComparisonPolicy.photoPairs(
      firstDetails,
      secondDetails,
    );
    final pair =
        pairs.where((p) => p.pose == _pose).firstOrNull ?? pairs.firstOrNull;
    final rows = ProgressCheckins.compareRows(firstDetails, secondDetails);
    final beforeDate = ProgressCheckinFormat.dayWithYear(
      firstDetails.session.capturedAt,
    );
    final afterDate = ProgressCheckinFormat.dayWithYear(
      secondDetails.session.capturedAt,
    );
    final videos = [
      ...firstDetails.items.where(
        (i) => i.file.type == ProgressMediaItemType.video,
      ),
      ...secondDetails.items.where(
        (i) => i.file.type == ProgressMediaItemType.video,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pair == null)
          const ProgressGalleryMessage(
            message: AppStrings.progressNoMatchingPose,
          )
        else ...[
          ProgressBeforeAfter(
            key: ValueKey('compare_${pair.pose.name}'),
            before: pair.first,
            after: pair.second,
            beforeLabel: beforeDate,
            afterLabel: afterDate,
          ),
          if (pairs.length > 1) ...[
            const SizedBox(height: AppCaptureTokens.tileGap),
            _PoseChips(
              poses: [for (final p in pairs) p.pose],
              selected: pair.pose,
              onSelected: (pose) => setState(() => _pose = pose),
            ),
          ],
        ],
        if (rows.isNotEmpty) ...[
          const SizedBox(height: AppCaptureTokens.gap),
          _ChangeTable(
            rows: rows,
            units: units,
            beforeLabel: ProgressCheckinFormat.day(
              firstDetails.session.capturedAt,
              DateTime.now(),
            ),
            afterLabel: ProgressCheckinFormat.day(
              secondDetails.session.capturedAt,
              DateTime.now(),
            ),
          ),
        ],
        if (videos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          ProgressComparisonColumns(
            stacked: true,
            first: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ProgressGalleryLabels.session(firstDetails.session)),
                for (final item in firstDetails.items.where(
                  (i) => i.file.type == ProgressMediaItemType.video,
                ))
                  ProgressSavedVideo(item: item),
              ],
            ),
            second: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ProgressGalleryLabels.session(secondDetails.session)),
                for (final item in secondDetails.items.where(
                  (i) => i.file.type == ProgressMediaItemType.video,
                ))
                  ProgressSavedVideo(item: item),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Which pose the before/after view shows.
class _PoseChips extends StatelessWidget {
  const _PoseChips({
    required this.poses,
    required this.selected,
    required this.onSelected,
  });

  final List<ProgressMediaPose> poses;
  final ProgressMediaPose selected;
  final ValueChanged<ProgressMediaPose> onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final pose in poses)
          Semantics(
            selected: pose == selected,
            button: true,
            inMutuallyExclusiveGroup: true,
            child: Material(
              key: ValueKey('compare_pose_${pose.name}'),
              color: pose == selected
                  ? cs.onSurface
                  : cs.surfaceContainerLowest,
              shape: StadiumBorder(
                side: pose == selected
                    ? BorderSide.none
                    : BorderSide(color: semantic.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onSelected(pose),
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
                        ProgressPhotoLabels.pose(pose),
                        style: AppTextStyles.labelMd.copyWith(
                          color: pose == selected ? cs.surface : cs.onSurface,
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

/// Before / after / change for each measurement taken in both.
class _ChangeTable extends StatelessWidget {
  const _ChangeTable({
    required this.rows,
    required this.units,
    required this.beforeLabel,
    required this.afterLabel,
  });

  final List<ProgressCompareRow> rows;
  final PreferredUnit units;
  final String beforeLabel;
  final String afterLabel;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final head = AppTextStyles.labelMd.copyWith(
      fontSize: AppFontSizes.sm,
      color: cs.onSurfaceVariant,
    );
    final number = AppTextStyles.labelMd.copyWith(
      fontSize: AppFontSizes.body,
      color: cs.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    if (MediaQuery.textScalerOf(context).scale(AppFontSizes.body) >
        AppFontSizes.body * AppCheckinTokens.largeTextScale) {
      return _stacked(context, number);
    }
    Widget cell(String text, TextStyle style) => Expanded(
      flex: AppCompareTableTokens.numberFlex,
      child: Text(text, textAlign: TextAlign.end, style: style),
    );
    return Container(
      key: const ValueKey('compare_table'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: context.semanticColors.line),
        borderRadius: BorderRadius.circular(AppCaptureTokens.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Spacer(flex: AppCompareTableTokens.labelFlex),
              cell(beforeLabel, head),
              cell(afterLabel, head),
              cell(ProgressDetailStrings.change, head),
            ],
          ),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: AppCompareTableTokens.labelFlex,
                    child: Text(
                      ProgressDetailStrings.metric(
                        ProgressCompareLabels.name(row.metric),
                        ProgressCompareLabels.unit(row.metric, units),
                      ),
                      style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
                    ),
                  ),
                  cell(
                    ProgressCompareLabels.number(row.metric, row.from, units),
                    number.copyWith(color: cs.onSurfaceVariant),
                  ),
                  cell(
                    ProgressCompareLabels.number(row.metric, row.to, units),
                    number,
                  ),
                  cell(
                    ProgressCompareLabels.change(row.metric, row.change, units),
                    number,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// One block per measurement: name, then before, after and change.
  Widget _stacked(BuildContext context, TextStyle number) {
    final cs = context.colorScheme;
    return Container(
      key: const ValueKey('compare_table'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: context.semanticColors.line),
        borderRadius: BorderRadius.circular(AppCaptureTokens.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed)
            Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ProgressDetailStrings.metric(
                      ProgressCompareLabels.name(row.metric),
                      ProgressCompareLabels.unit(row.metric, units),
                    ),
                    style: AppTextStyles.bodyMd.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  for (final (label, value) in [
                    (
                      beforeLabel,
                      ProgressCompareLabels.number(row.metric, row.from, units),
                    ),
                    (
                      afterLabel,
                      ProgressCompareLabels.number(row.metric, row.to, units),
                    ),
                    (
                      ProgressDetailStrings.change,
                      ProgressCompareLabels.change(
                        row.metric,
                        row.change,
                        units,
                      ),
                    ),
                  ])
                    Text(
                      ProgressDetailStrings.labelled(label, value),
                      style: number,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
