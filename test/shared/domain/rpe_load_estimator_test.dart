import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/rpe_load_estimator.dart';
import 'package:aedify/shared/domain/unit_conversion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('metric suggestions round down to 2.5 kg', () {
    final raw = RpeLoadEstimator.rawLoad(120, 5, 8)!;
    final load = RpeLoadEstimator.load(120, 5, 8)!;
    expect(load % RpeLoadEstimator.incrementKg, 0);
    expect(load, lessThanOrEqualTo(raw));
    expect(raw - load, lessThan(RpeLoadEstimator.incrementKg));
  });

  test('imperial suggestions round down to 5 lb and are stored in kg', () {
    final rawLb = UnitConversion.kilogramsToPounds(
      RpeLoadEstimator.rawLoad(120, 5, 8)!,
    );
    final load = RpeLoadEstimator.load(
      120,
      5,
      8,
      unit: PreferredUnit.imperial,
    )!;
    final pounds = UnitConversion.kilogramsToPounds(load);
    expect(pounds, closeTo(pounds.roundToDouble(), 1e-9));
    expect(pounds.round() % 5, 0);
    expect(pounds, lessThanOrEqualTo(rawLb));
    expect(rawLb - pounds, lessThan(RpeLoadEstimator.incrementLb));
  });

  test('small imperial loads keep a tenth of a pound', () {
    final load = RpeLoadEstimator.load(3, 10, 6, unit: PreferredUnit.imperial)!;
    final pounds = UnitConversion.kilogramsToPounds(load);
    expect(pounds, lessThan(RpeLoadEstimator.incrementLb));
    expect((pounds * 10).roundToDouble(), closeTo(pounds * 10, 1e-6));
  });
}
