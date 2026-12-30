import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/presentation/widgets/stats_sheets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AnalyticsChartPoint point(int day, double value) =>
      AnalyticsChartPoint(DateTime(2026, 10, day), value);

  test('no points gives no hold', () {
    expect(StatsPlateauHold.from(const []), isNull);
  });

  test('the hold starts where the best was first reached', () {
    final hold = StatsPlateauHold.from([
      point(1, 90),
      point(5, 100),
      point(12, 100),
      point(19, 98),
    ])!;
    expect(hold.bestKg, 100);
    expect(hold.firstBestIndex, 1);
    expect(hold.sessions, 3);
    expect(hold.weeks, 2);
  });

  test('a best set in the latest session holds for one week', () {
    final hold = StatsPlateauHold.from([point(1, 90), point(8, 95)])!;
    expect(hold.firstBestIndex, 1);
    expect(hold.sessions, 1);
    expect(hold.weeks, 1);
  });
}
