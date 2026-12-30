import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/unit_conversion.dart';

/// Formats and parses distances. Distances are always stored in metres; people
/// type and read them in metres, or yards with imperial units. Long distances
/// read as kilometres or miles.
abstract final class DistanceFormatter {
  /// Typed values from this length up read in kilometres or miles.
  static const _longFromMetres = UnitConversion.metresPerKilometre;
  static const _longFromYards = 1760.0;

  /// The value for an input field, in metres or yards: `400`, `2187`, `12.5`.
  /// Whole numbers from 100 up, so values fit narrow fields; one decimal
  /// below that for short efforts such as sled pushes.
  static String input(double? metres, PreferredUnit unit) {
    if (metres == null) return '';
    final value = unit.toDisplayDistance(metres);
    return _trim(value, fractionDigits: value >= 100 ? 0 : 1);
  }

  /// Parses a typed metres or yards value into metres. Returns null for
  /// blank, invalid, zero or negative input.
  static double? parse(String text, PreferredUnit unit) {
    final value = double.tryParse(text.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite || value <= 0) return null;
    return unit.toCanonicalDistance(value);
  }

  /// A short label: `400 m`, `2.5 km`, `440 yd`, `1.2 mi`.
  static String label(double metres, PreferredUnit unit) {
    if (unit.isImperial) {
      final yards = UnitConversion.metresToYards(metres);
      if (yards >= _longFromYards) {
        return '${_trim(metres / UnitConversion.metresPerMile, fractionDigits: 2)} '
            '${AppStrings.milesUnitAbbreviation}';
      }
      return '${_trim(yards, fractionDigits: 0)} '
          '${AppStrings.yardsUnitAbbreviation}';
    }
    if (metres >= _longFromMetres) {
      return '${_trim(metres / UnitConversion.metresPerKilometre, fractionDigits: 2)} '
          '${AppStrings.kilometresUnitAbbreviation}';
    }
    return '${_trim(metres, fractionDigits: 0)} '
        '${AppStrings.metresUnitAbbreviation}';
  }

  /// Seconds per kilometre, or per mile with imperial units. Null when either
  /// value is missing or not positive.
  static double? paceSeconds({
    required double? metres,
    required int? seconds,
    required PreferredUnit unit,
  }) {
    if (metres == null || seconds == null || metres <= 0 || seconds <= 0) {
      return null;
    }
    final per = unit.isImperial
        ? UnitConversion.metresPerMile
        : UnitConversion.metresPerKilometre;
    return seconds * per / metres;
  }

  /// A pace label such as `5:05 /km`, or null when there is no pace.
  static String? pace({
    required double? metres,
    required int? seconds,
    required PreferredUnit unit,
  }) {
    if (metres == null || seconds == null || metres <= 0 || seconds <= 0) {
      return null;
    }
    return paceFromSecondsPerMetre(seconds / metres, unit);
  }

  /// A pace label from seconds per metre: `5:05 /km` or `8:11 /mi`.
  static String paceFromSecondsPerMetre(
    double secondsPerMetre,
    PreferredUnit unit,
  ) {
    final per = unit.isImperial
        ? UnitConversion.metresPerMile
        : UnitConversion.metresPerKilometre;
    final total = (secondsPerMetre * per).round();
    final clock = '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
    return AppStrings.pacePer(clock, unit.longDistanceUnit);
  }

  static String _trim(double value, {required int fractionDigits}) {
    final fixed = value.toStringAsFixed(fractionDigits);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
