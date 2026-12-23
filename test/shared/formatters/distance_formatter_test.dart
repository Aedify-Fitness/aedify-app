import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/formatters/distance_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const metric = PreferredUnit.metric;
  const imperial = PreferredUnit.imperial;

  test('input is whole from 100 up and keeps one decimal below', () {
    expect(DistanceFormatter.input(null, metric), '');
    expect(DistanceFormatter.input(400, metric), '400');
    expect(DistanceFormatter.input(402.6, metric), '403');
    expect(DistanceFormatter.input(12.5, metric), '12.5');
    expect(DistanceFormatter.input(20, metric), '20');
    expect(DistanceFormatter.input(402.336, imperial), '440');
    expect(DistanceFormatter.input(2000, imperial), '2187');
  });

  test('parse reads metres or yards and rejects blank, zero and junk', () {
    expect(DistanceFormatter.parse('400', metric), 400);
    expect(DistanceFormatter.parse(' 2,5 ', metric), 2.5);
    expect(DistanceFormatter.parse('440', imperial), closeTo(402.336, 1e-9));
    for (final bad in ['', '  ', '0', '-5', 'abc']) {
      expect(DistanceFormatter.parse(bad, metric), isNull, reason: bad);
    }
  });

  test('labels switch to km or miles for long distances', () {
    expect(DistanceFormatter.label(400, metric), '400 m');
    expect(DistanceFormatter.label(999.6, metric), '1000 m');
    expect(DistanceFormatter.label(1000, metric), '1 km');
    expect(DistanceFormatter.label(5250, metric), '5.25 km');
    expect(DistanceFormatter.label(402.336, imperial), '440 yd');
    expect(DistanceFormatter.label(1609.344, imperial), '1 mi');
    expect(DistanceFormatter.label(4828.032, imperial), '3 mi');
  });

  test('pace is per kilometre or per mile and needs both values', () {
    expect(
      DistanceFormatter.pace(metres: 2000, seconds: 600, unit: metric),
      '5:00 /km',
    );
    expect(
      DistanceFormatter.pace(metres: 1609.344, seconds: 491, unit: imperial),
      '8:11 /mi',
    );
    expect(
      DistanceFormatter.pace(metres: 2000, seconds: null, unit: metric),
      isNull,
    );
    expect(
      DistanceFormatter.pace(metres: 0, seconds: 600, unit: metric),
      isNull,
    );
  });
}
