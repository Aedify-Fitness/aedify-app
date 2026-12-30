import 'package:aedify/features/progress_media/domain/progress_checkins.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime.utc(2026, 12, 1);
  ProgressMediaItem item(ProgressMediaPose pose, {bool video = false}) =>
      ProgressMediaItem(
        file: ProgressMediaFileDraft(
          id: pose.name,
          type: video
              ? ProgressMediaItemType.video
              : ProgressMediaItemType.photo,
          pose: pose,
          source: ProgressMediaSource.camera,
          relativePath: 'x',
        ),
        fileSizeBytes: 1,
        isFileAvailable: true,
      );
  ProgressMediaSessionDetails details(
    List<ProgressMediaItem> items, {
    double? weight,
    ProgressMeasurementSnapshot? measurements,
  }) => ProgressMediaSessionDetails(
    session: ProgressMediaSession(
      id: 's',
      capturedAt: at,
      mediaType: ProgressMediaType.photoSet,
      isBaseline: false,
      isCompletePoseSet: false,
      storageSizeBytes: 1,
      createdAt: at,
      updatedAt: at,
      bodyweightKg: weight,
    ),
    items: items,
    measurements: measurements,
  );

  test('deltas compare only metrics recorded in both check-ins', () {
    final baseline = details(
      const [],
      weight: 84.6,
      measurements: ProgressMeasurementSnapshot(
        measuredAt: at,
        waistCm: 86,
        leftArmCm: 36,
      ),
    );
    final latest = details(
      const [],
      measurements: ProgressMeasurementSnapshot(
        measuredAt: at,
        bodyweightKg: 81.9,
        waistCm: 82.5,
        rightArmCm: 37,
      ),
    );
    final deltas = ProgressCheckins.deltas(baseline, latest);
    expect(deltas.map((d) => d.metric), [
      ProgressDeltaMetric.bodyweight,
      ProgressDeltaMetric.waist,
    ]);
    expect(deltas.first.change, closeTo(-2.7, 1e-9));
    expect(deltas.last.change, closeTo(-3.5, 1e-9));
  });

  test('summaries name four views, one pose, several photos and video', () {
    final four = ProgressCheckins.summary(
      details([
        for (final pose in const [
          ProgressMediaPose.front,
          ProgressMediaPose.back,
          ProgressMediaPose.leftSide,
          ProgressMediaPose.rightSide,
        ])
          item(pose),
      ]),
    );
    expect(four.content, ProgressCheckinContent.fourViews);
    final one = ProgressCheckins.summary(
      details([
        item(ProgressMediaPose.back),
        item(ProgressMediaPose.allSidesVideo, video: true),
      ]),
    );
    expect(one.content, ProgressCheckinContent.onePose);
    expect(one.pose, ProgressMediaPose.back);
    expect(one.hasVideo, isTrue);
    expect(
      ProgressCheckins.summary(
        details([item(ProgressMediaPose.front), item(ProgressMediaPose.back)]),
      ).content,
      ProgressCheckinContent.somePhotos,
    );
    expect(
      ProgressCheckins.summary(
        details([item(ProgressMediaPose.allSidesVideo, video: true)]),
      ).content,
      ProgressCheckinContent.videoOnly,
    );
  });

  test('pose slots keep front, back, left, right order', () {
    final slots = ProgressCheckins.poseSlots(
      details([
        item(ProgressMediaPose.rightSide),
        item(ProgressMediaPose.front),
      ]),
    );
    expect(slots.map((s) => s?.file.pose), [
      ProgressMediaPose.front,
      null,
      null,
      ProgressMediaPose.rightSide,
    ]);
  });

  test('days until counts local calendar days', () {
    final now = DateTime(2026, 12, 17, 23);
    expect(ProgressCheckins.daysUntil(DateTime(2026, 12, 22, 9), now), 5);
    expect(ProgressCheckins.daysUntil(DateTime(2026, 12, 17, 9), now), 0);
  });

  test('date presets end today and are recognised again', () {
    final now = DateTime(2026, 12, 17, 18);
    final range = ProgressDatePreset.last30Days.range(now)!;
    expect(range.from, DateTime(2026, 11, 18));
    expect(range.through, DateTime(2026, 12, 17));
    expect(
      ProgressDatePreset.matching(range.from, range.through, now),
      ProgressDatePreset.last30Days,
    );
    expect(ProgressDatePreset.thisYear.range(now)!.from, DateTime(2026));
    expect(ProgressDatePreset.allTime.range(now), isNull);
    expect(
      ProgressDatePreset.matching(null, null, now),
      ProgressDatePreset.allTime,
    );
    expect(
      ProgressDatePreset.matching(DateTime(2026, 12, 1), null, now),
      isNull,
    );
  });
}
