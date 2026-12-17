import 'package:aedify/features/analytics/application/analytics_view_mapper.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/strength_baseline.dart';

abstract final class StrengthBaselineTrend {
  static List<AnalyticsChartPoint> merge(
    List<AnalyticsChartPoint> estimates,
    StrengthBaseline? baseline, {
    required AnalyticsRange range,
    required DateTime now,
  }) {
    final from = AnalyticsViewMapper.rangeStart(range, now);
    return [
      ...estimates,
      if (baseline != null &&
          !baseline.recordedAt.isAfter(now) &&
          (from == null || !baseline.recordedAt.isBefore(from)))
        AnalyticsChartPoint(
          baseline.recordedAt,
          baseline.weightKg,
          isUserEnteredMax: true,
        ),
    ]..sort((a, b) => a.date.compareTo(b.date));
  }
}
