import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const metric = PreferredUnit.metric;
  const imperial = PreferredUnit.imperial;

  test('input shows kg or lb with up to two decimals', () {
    expect(WeightFormatter.input(null, metric), '');
    expect(WeightFormatter.input(80, metric), '80');
    expect(WeightFormatter.input(82.5, metric), '82.5');
    expect(WeightFormatter.input(100, imperial), '220.46');
    expect(WeightFormatter.input(102.0582, imperial), '225');
  });

  test('parse reads kg or lb and stores kg', () {
    expect(WeightFormatter.parse('', metric), isNull);
    expect(WeightFormatter.parse('abc', metric), isNull);
    expect(WeightFormatter.parse('42,5', metric), 42.5);
    expect(WeightFormatter.parse('225', imperial), closeTo(102.0582, 1e-4));
  });

  test('typed pounds survive the round trip through kilograms', () {
    for (final pounds in ['45', '135', '182.5', '225', '315', '405']) {
      final kg = WeightFormatter.parse(pounds, imperial)!;
      expect(WeightFormatter.input(kg, imperial), pounds);
    }
  });

  test('label adds the unit', () {
    expect(
      WeightFormatter.label(80, metric),
      '80 ${AppStrings.metricWeightUnit}',
    );
    expect(
      WeightFormatter.label(102.0582, imperial),
      '225 ${AppStrings.imperialWeightUnit}',
    );
  });
}
