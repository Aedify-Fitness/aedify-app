import 'package:aedify/features/progress_media/domain/progress_gallery.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';

/// Values compared between the baseline and latest check-in.
enum ProgressDeltaMetric { bodyweight, waist, leftArm, rightArm }

/// Change in one metric, in canonical units (kg or cm).
class ProgressDelta {
  const ProgressDelta(this.metric, this.change);
  final ProgressDeltaMetric metric;
  final double change;
}

/// Values in the Compare page's change table, in display order.
enum ProgressCompareMetric {
  bodyweight,
  waist,
  chest,
  hips,
  leftArm,
  rightArm,
  leftThigh,
  rightThigh;

  bool get isWeight => this == bodyweight;
}

/// One change-table row, in canonical units (kg or cm).
class ProgressCompareRow {
  const ProgressCompareRow(this.metric, this.from, this.to);
  final ProgressCompareMetric metric;
  final double from;
  final double to;
  double get change => to - from;
}

/// What a check-in holds, for its one-line timeline summary.
enum ProgressCheckinContent { fourViews, onePose, somePhotos, videoOnly }

class ProgressCheckinSummary {
  const ProgressCheckinSummary({
    required this.content,
    required this.photoCount,
    required this.hasVideo,
    this.pose,
  });
  final ProgressCheckinContent content;
  final int photoCount;
  final bool hasVideo;

  /// The single pose when [content] is [ProgressCheckinContent.onePose].
  final ProgressMediaPose? pose;
}

/// Read-only derivations for the check-ins timeline; nothing is persisted.
abstract final class ProgressCheckins {
  static double? bodyweight(ProgressMediaSessionDetails details) =>
      details.session.bodyweightKg ?? details.measurements?.bodyweightKg;

  /// Only metrics recorded in both check-ins are compared.
  static List<ProgressDelta> deltas(
    ProgressMediaSessionDetails baseline,
    ProgressMediaSessionDetails latest,
  ) {
    double? value(ProgressMediaSessionDetails d, ProgressDeltaMetric m) =>
        switch (m) {
          ProgressDeltaMetric.bodyweight => bodyweight(d),
          ProgressDeltaMetric.waist => d.measurements?.waistCm,
          ProgressDeltaMetric.leftArm => d.measurements?.leftArmCm,
          ProgressDeltaMetric.rightArm => d.measurements?.rightArmCm,
        };
    return [
      for (final metric in ProgressDeltaMetric.values)
        if (value(baseline, metric) case final from?)
          if (value(latest, metric) case final to?)
            ProgressDelta(metric, to - from),
    ];
  }

  /// A check-in's value for [metric], or null when it wasn't measured.
  static double? value(
    ProgressMediaSessionDetails d,
    ProgressCompareMetric metric,
  ) => switch (metric) {
    ProgressCompareMetric.bodyweight => bodyweight(d),
    ProgressCompareMetric.waist => d.measurements?.waistCm,
    ProgressCompareMetric.chest => d.measurements?.chestCm,
    ProgressCompareMetric.hips => d.measurements?.hipsCm,
    ProgressCompareMetric.leftArm => d.measurements?.leftArmCm,
    ProgressCompareMetric.rightArm => d.measurements?.rightArmCm,
    ProgressCompareMetric.leftThigh => d.measurements?.leftThighCm,
    ProgressCompareMetric.rightThigh => d.measurements?.rightThighCm,
  };

  /// Change-table rows for metrics recorded in both check-ins.
  static List<ProgressCompareRow> compareRows(
    ProgressMediaSessionDetails from,
    ProgressMediaSessionDetails to,
  ) => [
    for (final metric in ProgressCompareMetric.values)
      if (value(from, metric) case final a?)
        if (value(to, metric) case final b?) ProgressCompareRow(metric, a, b),
  ];

  /// The first pose (front, back, left, right) photographed in both.
  static ProgressMediaPosePair? coverPair(
    ProgressMediaSessionDetails baseline,
    ProgressMediaSessionDetails latest,
  ) => ProgressComparisonPolicy.photoPairs(baseline, latest).firstOrNull;

  /// Photos per pose, in front/back/left/right order (null where missing).
  static List<ProgressMediaItem?> poseSlots(
    ProgressMediaSessionDetails details,
  ) => [
    for (final pose in const [
      ProgressMediaPose.front,
      ProgressMediaPose.back,
      ProgressMediaPose.leftSide,
      ProgressMediaPose.rightSide,
    ])
      details.items
          .where(
            (i) =>
                i.file.type == ProgressMediaItemType.photo &&
                i.file.pose == pose,
          )
          .firstOrNull,
  ];

  static ProgressCheckinSummary summary(ProgressMediaSessionDetails details) {
    final photos = details.items
        .where((i) => i.file.type == ProgressMediaItemType.photo)
        .toList();
    final hasVideo = details.items.any(
      (i) => i.file.type == ProgressMediaItemType.video,
    );
    final poses = photos.map((i) => i.file.pose).toSet();
    final content = photos.isEmpty
        ? ProgressCheckinContent.videoOnly
        : poses.containsAll(const [
            ProgressMediaPose.front,
            ProgressMediaPose.back,
            ProgressMediaPose.leftSide,
            ProgressMediaPose.rightSide,
          ])
        ? ProgressCheckinContent.fourViews
        : photos.length == 1
        ? ProgressCheckinContent.onePose
        : ProgressCheckinContent.somePhotos;
    return ProgressCheckinSummary(
      content: content,
      photoCount: photos.length,
      hasVideo: hasVideo,
      pose: content == ProgressCheckinContent.onePose
          ? photos.single.file.pose
          : null,
    );
  }

  /// Whole local days from [now] to [due]; negative when overdue.
  static int daysUntil(DateTime due, DateTime now) {
    final a = due.toLocal();
    final b = now.toLocal();
    return DateTime.utc(
      a.year,
      a.month,
      a.day,
    ).difference(DateTime.utc(b.year, b.month, b.day)).inDays;
  }
}

/// Quick date ranges offered in the filter sheet.
enum ProgressDatePreset {
  last30Days,
  last3Months,
  thisYear,
  allTime;

  /// Local day range ending today, or null for all time.
  ({DateTime from, DateTime through})? range(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (this) {
      last30Days => (
        from: today.subtract(const Duration(days: 29)),
        through: today,
      ),
      last3Months => (
        from: DateTime(today.year, today.month - 3, today.day),
        through: today,
      ),
      thisYear => (from: DateTime(today.year), through: today),
      allTime => null,
    };
  }

  /// The preset whose range is exactly [from]–[through], if any.
  static ProgressDatePreset? matching(
    DateTime? from,
    DateTime? through,
    DateTime now,
  ) {
    for (final preset in values) {
      final range = preset.range(now);
      if (range == null) {
        if (from == null && through == null) return preset;
      } else if (range.from == from && range.through == through) {
        return preset;
      }
    }
    return null;
  }
}
