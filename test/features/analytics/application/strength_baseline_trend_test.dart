import 'package:aedify/features/analytics/application/strength_baseline_trend.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/strength_baseline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 7, 12);
  StrengthBaseline baseline(DateTime at) => StrengthBaseline(
    exerciseId: 4,
    exerciseName: 'Barbell Bench Press',
    weightKg: 80,
    recordedAt: at,
  );

  test(
    'known max is a dated first strength point, independent of estimated set values',
    () {
      final estimates = [AnalyticsChartPoint(now, 90)];
      final points = StrengthBaselineTrend.merge(
        estimates,
        baseline(now.subtract(const Duration(days: 2))),
        range: AnalyticsRange.allTime,
        now: now,
      );
      expect(points.map((p) => p.value), [80, 90]);
      expect(points.map((p) => p.isUserEnteredMax), [true, false]);
      expect(estimates, hasLength(1));
    },
  );
  test(
    'older baselines require All time and future dates are not backdated',
    () {
      final old = baseline(DateTime(2026, 1, 1));
      for (final range in [
        AnalyticsRange.fourWeeks,
        AnalyticsRange.twelveWeeks,
      ]) {
        expect(
          StrengthBaselineTrend.merge([], old, range: range, now: now),
          isEmpty,
        );
      }
      expect(
        StrengthBaselineTrend.merge(
          [],
          old,
          range: AnalyticsRange.allTime,
          now: now,
        ),
        hasLength(1),
      );
      expect(
        StrengthBaselineTrend.merge(
          [],
          baseline(now.add(const Duration(days: 1))),
          range: AnalyticsRange.allTime,
          now: now,
        ),
        isEmpty,
      );
      expect(
        StrengthBaselineTrend.merge(
          [],
          null,
          range: AnalyticsRange.allTime,
          now: now,
        ),
        isEmpty,
      );
    },
  );
  test(
    'a later profile edit retains its date after earlier logged sessions',
    () {
      final points = StrengthBaselineTrend.merge(
        [AnalyticsChartPoint(now.subtract(const Duration(days: 3)), 90)],
        baseline(now),
        range: AnalyticsRange.allTime,
        now: now,
      );
      expect(points.map((p) => p.value), [90, 80]);
    },
  );
}
