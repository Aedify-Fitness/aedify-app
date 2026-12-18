import 'package:aedify/features/progress_media/application/progress_gallery_providers.dart';
import 'package:aedify/features/progress_media/application/progress_reminder_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_checkins.dart';
import 'package:aedify/features/progress_media/domain/progress_gallery.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/domain/progress_reminder.dart';
import 'package:aedify/features/progress_media/presentation/progress_photo_components.dart';
import 'package:aedify/features/progress_media/presentation/progress_reminder_screen.dart';
import 'package:aedify/features/progress_media/progress_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Formatting shared by the check-ins timeline and filter sheet.
abstract final class ProgressCheckinFormat {
  static bool largeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
      AppFontSizes.sm * AppCheckinTokens.largeTextScale;

  static String day(DateTime date, DateTime now) {
    final local = date.toLocal();
    return local.year == now.year
        ? DateFormat('d MMM').format(local)
        : DateFormat('d MMM y').format(local);
  }

  static String dayWithYear(DateTime date) =>
      DateFormat('d MMM y').format(date.toLocal());

  static String weight(double kg, PreferredUnit unit) =>
      '${NumberFormat('0.0').format(unit.toDisplayWeight(kg))} ${unit.weightUnit}';

  static String delta(ProgressDelta delta, PreferredUnit unit) {
    final weight = delta.metric == ProgressDeltaMetric.bodyweight;
    final value = weight
        ? unit.toDisplayWeight(delta.change)
        : unit.toDisplayHeight(delta.change);
    final rounded = double.parse(value.toStringAsFixed(1));
    final sign = rounded > 0
        ? '+'
        : rounded < 0
        ? '−'
        : '';
    return '$sign${NumberFormat('0.0').format(rounded.abs())} '
        '${weight ? unit.weightUnit : unit.heightUnit}';
  }

  static String metric(ProgressDeltaMetric metric) => switch (metric) {
    ProgressDeltaMetric.bodyweight => AppStrings.bodyweight,
    ProgressDeltaMetric.waist => AppStrings.progressWaist,
    ProgressDeltaMetric.leftArm => AppStrings.progressLeftArm,
    ProgressDeltaMetric.rightArm => AppStrings.progressRightArm,
  };

  static String type(ProgressMediaType? type) => switch (type) {
    null => ProgressStrings.all,
    ProgressMediaType.photoSet => ProgressStrings.photosOption,
    ProgressMediaType.video => ProgressStrings.videosOption,
    ProgressMediaType.both => ProgressStrings.mixedOption,
  };

  static String pose(ProgressMediaPose? pose) =>
      pose == null ? ProgressStrings.all : ProgressPhotoLabels.pose(pose);

  static String summary(ProgressCheckinSummary summary) {
    final photos = switch (summary.content) {
      ProgressCheckinContent.fourViews => ProgressStrings.fourViewSet,
      ProgressCheckinContent.onePose => ProgressStrings.posePhoto(
        ProgressPhotoLabels.pose(summary.pose!),
      ),
      ProgressCheckinContent.somePhotos => ProgressStrings.photos(
        summary.photoCount,
      ),
      ProgressCheckinContent.videoOnly => ProgressStrings.video,
    };
    return summary.hasVideo &&
            summary.content != ProgressCheckinContent.videoOnly
        ? ProgressStrings.withVideo(photos)
        : photos;
  }

  static String cadence(ProgressReminderCadence? cadence) => switch (cadence) {
    ProgressReminderCadence.twoWeeks => ProgressStrings.everyTwoWeeks,
    ProgressReminderCadence.threeMonths => ProgressStrings.everyThreeMonths,
    _ => ProgressStrings.monthly,
  };
}

/// Round 44 px header control.
class ProgressHeaderButton extends StatelessWidget {
  const ProgressHeaderButton({
    super.key,
    required this.asset,
    required this.tooltip,
    required this.onPressed,
  });
  final String asset;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      fixedSize: const Size.square(AppCheckinTokens.headerButton),
      minimumSize: const Size.square(AppCheckinTokens.headerButton),
    ),
    icon: SvgPicture.asset(
      asset,
      width: AppCheckinTokens.headerIcon,
      height: AppCheckinTokens.headerIcon,
      colorFilter: ColorFilter.mode(
        context.colorScheme.onSurface,
        BlendMode.srcIn,
      ),
    ),
  );
}

/// A saved photo cropped to fill its slot, or a quiet placeholder.
class ProgressCheckinImage extends ConsumerWidget {
  const ProgressCheckinImage({
    super.key,
    required this.item,
    required this.radius,
    this.placeholder,
  });
  final ProgressMediaItem? item;
  final double radius;
  final String? placeholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = this.item;
    final bytes = item == null || !item.isFileAvailable
        ? null
        : ref.watch(ProgressGalleryProviders.imageProvider(item)).asData?.value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: context.semanticColors.surface2,
        child: bytes == null
            ? Center(
                child: placeholder == null
                    ? null
                    : Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: Text(
                          placeholder!,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.labelSm.copyWith(
                            fontWeight: FontWeight.w400,
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
              )
            : Image.memory(
                bytes,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                semanticLabel: ProgressPhotoLabels.pose(item!.file.pose),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
      ),
    );
  }
}

/// Baseline vs latest: matching photos, dates, weights and changes.
class ProgressCompareCard extends ConsumerWidget {
  const ProgressCompareCard({
    super.key,
    required this.baselineId,
    required this.latestId,
    required this.unit,
    required this.now,
  });
  final String baselineId;
  final String latestId;
  final PreferredUnit unit;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.colorScheme;
    final baseline = ref
        .watch(ProgressGalleryProviders.detailProvider(baselineId))
        .asData
        ?.value;
    final latest = ref
        .watch(ProgressGalleryProviders.detailProvider(latestId))
        .asData
        ?.value;
    final pair = baseline == null || latest == null
        ? null
        : ProgressCheckins.coverPair(baseline, latest);
    final deltas = baseline == null || latest == null
        ? const <ProgressDelta>[]
        : ProgressCheckins.deltas(baseline, latest);
    String caption(ProgressMediaSessionDetails? details) {
      if (details == null) return '';
      final weight = ProgressCheckins.bodyweight(details);
      return ProgressStrings.photoCaption(
        ProgressCheckinFormat.day(details.session.capturedAt, now),
        weight == null ? null : ProgressCheckinFormat.weight(weight, unit),
      );
    }

    final caption2 = AppTextStyles.labelSm.copyWith(
      fontWeight: FontWeight.w400,
      color: cs.onSurfaceVariant,
    );
    Widget photo(ProgressMediaItem? item, String label, String text) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: AppCheckinTokens.photoAspect,
          child: ProgressCheckinImage(
            item: item,
            radius: AppCheckinTokens.photoRadius,
            placeholder: label,
          ),
        ),
        const SizedBox(height: AppSpacing.snug),
        Text(text, style: caption2),
      ],
    );
    return Material(
      key: const ValueKey('progress_compare'),
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppCheckinTokens.compareRadius),
        side: BorderSide(color: context.semanticColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushNamed(AppRoutes.progressCompare().name),
        child: Padding(
          padding: const EdgeInsets.all(AppCheckinTokens.comparePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    Text(
                      AppStrings.progressBaselineLatest,
                      style: AppTextStyles.labelMd.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                    if (pair != null)
                      Text(
                        ProgressStrings.poseView(
                          ProgressPhotoLabels.pose(pair.pose),
                        ),
                        style: caption2,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.compact),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: photo(
                      pair?.first,
                      ProgressStrings.noPhoto,
                      caption(baseline),
                    ),
                  ),
                  const SizedBox(width: AppCheckinTokens.gap),
                  Expanded(
                    child: photo(
                      pair?.second,
                      ProgressStrings.noPhoto,
                      caption(latest),
                    ),
                  ),
                ],
              ),
              if (deltas.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.compact),
                _DeltaGrid(deltas: deltas, unit: unit),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeltaGrid extends StatelessWidget {
  const _DeltaGrid({required this.deltas, required this.unit});
  final List<ProgressDelta> deltas;
  final PreferredUnit unit;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppCheckinTokens.gap;
      var columns = deltas.length;
      while (columns > 1 &&
          ((constraints.maxWidth - gap * (columns - 1)) / columns <
                  AppCheckinTokens.deltaMinWidth ||
              ProgressCheckinFormat.largeText(context))) {
        columns = columns > 2 && !ProgressCheckinFormat.largeText(context)
            ? 2
            : 1;
      }
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final delta in deltas)
            SizedBox(
              width: width,
              child: DecoratedBox(
                key: ValueKey('progress_delta_${delta.metric.name}'),
                decoration: BoxDecoration(
                  color: context.colorScheme.surface,
                  borderRadius: BorderRadius.circular(
                    AppCheckinTokens.deltaRadius,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppCheckinTokens.deltaPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ProgressCheckinFormat.metric(delta.metric),
                        style: AppTextStyles.labelXs.copyWith(
                          fontSize: AppFontSizes.xs,
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      Text(
                        ProgressCheckinFormat.delta(delta, unit),
                        style: AppTextStyles.titleMd.copyWith(
                          fontFamily: AppTextStyles.interTight,
                          color: context.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Next check-in, or the reminder status; the first-session cadence prompt
/// keeps its existing panel.
class ProgressReminderBanner extends ConsumerWidget {
  const ProgressReminderBanner({super.key, required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref
        .watch(ProgressReminderProviders.controllerProvider)
        .asData
        ?.value;
    if (view == null || view.status == ProgressReminderStatus.noSession) {
      return const SizedBox.shrink();
    }
    if (view.context.reminder.canPrompt) return const ProgressReminderPanel();
    final semantic = context.semanticColors;
    final body = AppTextStyles.bodyMd.copyWith(
      color: context.colorScheme.onSurface,
    );
    final next = view.context.reminder.nextReminderAt;
    final text = view.status == ProgressReminderStatus.scheduled && next != null
        ? TextSpan(
            style: body,
            children: [
              TextSpan(
                text: ProgressStrings.nextIn(
                  ProgressCheckins.daysUntil(next, now),
                ),
                style: body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: semantic.iris,
                ),
              ),
              TextSpan(
                text: ProgressStrings.reminderOn(
                  ProgressCheckinFormat.cadence(view.context.reminder.cadence),
                ),
              ),
            ],
          )
        : TextSpan(text: ProgressReminderLabels.status(view), style: body);
    return Material(
      key: const ValueKey('progress_reminder_banner'),
      color: semantic.irisSoft,
      borderRadius: BorderRadius.circular(AppCheckinTokens.bannerRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushNamed(AppRoutes.progressReminders().name),
        child: Padding(
          padding: const EdgeInsets.all(AppCheckinTokens.comparePadding),
          child: Row(
            children: [
              SvgPicture.asset(
                OutlinedSvgAssets.calendar,
                width: AppCheckinTokens.bannerIcon,
                height: AppCheckinTokens.bannerIcon,
                colorFilter: ColorFilter.mode(semantic.iris, BlendMode.srcIn),
              ),
              const SizedBox(width: AppSpacing.compact),
              Expanded(child: Text.rich(text)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One timeline row: pose thumbnails, date, contents and weight.
class ProgressCheckinRow extends ConsumerWidget {
  const ProgressCheckinRow({
    super.key,
    required this.session,
    required this.unit,
    required this.now,
  });
  final ProgressMediaSession session;
  final PreferredUnit unit;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.colorScheme;
    final details = ref
        .watch(ProgressGalleryProviders.detailProvider(session.id))
        .asData
        ?.value;
    final slots = details == null
        ? const <ProgressMediaItem?>[null, null, null, null]
        : ProgressCheckins.poseSlots(details);
    final weight = details == null
        ? session.bodyweightKg
        : ProgressCheckins.bodyweight(details);
    final contents = details == null
        ? null
        : ProgressCheckinFormat.summary(ProgressCheckins.summary(details));
    final meta = [
      ?contents,
      if (weight != null) ProgressCheckinFormat.weight(weight, unit),
    ].join(' · ');
    final large = ProgressCheckinFormat.largeText(context);
    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: Text(
          AppStrings.progressBaseline,
          style: AppTextStyles.labelXs.copyWith(
            fontSize: AppFontSizes.xs,
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
        ),
      ),
    );
    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppCheckinTokens.rowRadius),
        side: BorderSide(color: context.semanticColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('progress_session_${session.id}'),
        onTap: () => context.pushNamed(
          AppRoutes.progressSession().name,
          pathParameters: {'id': session.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppCheckinTokens.rowPadding),
          child: Row(
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  width:
                      AppCheckinTokens.thumbWidth * 2 +
                      AppCheckinTokens.thumbGap,
                  child: Wrap(
                    spacing: AppCheckinTokens.thumbGap,
                    runSpacing: AppCheckinTokens.thumbGap,
                    children: [
                      for (final item in slots)
                        SizedBox(
                          width: AppCheckinTokens.thumbWidth,
                          height: AppCheckinTokens.thumbHeight,
                          child: ProgressCheckinImage(
                            item: item,
                            radius: AppCheckinTokens.thumbRadius,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ProgressCheckinFormat.day(session.capturedAt, now),
                      style: AppTextStyles.labelMd.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      AppWhiteSpace.hXxs,
                      Text(
                        meta,
                        style: AppTextStyles.labelSm.copyWith(
                          fontWeight: FontWeight.w400,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                    // Large text: the badge sits under the date.
                    if (session.isBaseline && large) ...[
                      AppWhiteSpace.hXs,
                      badge,
                    ],
                  ],
                ),
              ),
              if (session.isBaseline && !large) ...[AppWhiteSpace.wSm, badge],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Type All ▾" chip; ink when the filter is set.
class ProgressFilterChip extends StatelessWidget {
  const ProgressFilterChip({
    super.key,
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });
  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final fg = active ? cs.surface : cs.onSurface;
    final style = AppTextStyles.labelSm.copyWith(color: fg);
    return Semantics(
      button: true,
      label: '$label $value',
      excludeSemantics: true,
      child: Material(
        color: active ? cs.onSurface : cs.surfaceContainerLowest,
        shape: StadiumBorder(
          side: active
              ? BorderSide.none
              : BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppCheckinTokens.chipHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.compact,
                right: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: style.copyWith(
                      fontWeight: FontWeight.w400,
                      color: fg.withValues(
                        alpha: AppCheckinTokens.chipLabelOpacity,
                      ),
                    ),
                  ),
                  AppWhiteSpace.wXs,
                  Text(
                    value,
                    style: style.copyWith(fontWeight: FontWeight.w600),
                  ),
                  AppWhiteSpace.wXxs,
                  SvgPicture.asset(
                    OutlinedSvgAssets.chevronDown,
                    width: AppCheckinTokens.chipIcon,
                    height: AppCheckinTokens.chipIcon,
                    colorFilter: ColorFilter.mode(fg, BlendMode.srcIn),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Filter chip values and the "Showing …" summary for a filter.
abstract final class ProgressFilterLabels {
  static String preset(ProgressDatePreset preset) => switch (preset) {
    ProgressDatePreset.last30Days => ProgressStrings.last30Days,
    ProgressDatePreset.last3Months => ProgressStrings.last3Months,
    ProgressDatePreset.thisYear => ProgressStrings.thisYear,
    ProgressDatePreset.allTime => ProgressStrings.allTime,
  };

  static String date(ProgressGalleryFilter filter, DateTime now) {
    if (filter.from == null && filter.through == null) {
      return ProgressStrings.all;
    }
    final preset = ProgressDatePreset.matching(
      filter.from,
      filter.through,
      now,
    );
    if (preset != null) return ProgressFilterLabels.preset(preset);
    return ProgressStrings.range(
      filter.from == null
          ? ProgressStrings.anyDate
          : ProgressCheckinFormat.day(filter.from!, now),
      filter.through == null
          ? ProgressStrings.anyDate
          : ProgressCheckinFormat.day(filter.through!, now),
    );
  }

  static String showing(ProgressGalleryFilter filter, DateTime now) {
    final subject = filter.pose != null
        ? ProgressStrings.posePhotos(ProgressPhotoLabels.pose(filter.pose!))
        : switch (filter.type) {
            null => ProgressStrings.allCheckIns,
            ProgressMediaType.photoSet => ProgressStrings.photoCheckIns,
            ProgressMediaType.video => ProgressStrings.videoCheckIns,
            ProgressMediaType.both => ProgressStrings.mixedCheckIns,
          };
    final range = filter.from == null && filter.through == null
        ? null
        : ProgressStrings.rangeWords(
            filter.from == null
                ? ProgressStrings.theStart
                : ProgressCheckinFormat.day(filter.from!, now),
            filter.through == null
                ? ProgressStrings.today
                : ProgressCheckinFormat.day(filter.through!, now),
          );
    return ProgressStrings.showing(subject, range);
  }
}
