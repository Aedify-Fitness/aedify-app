import 'package:aedify/shared/domain/preferred_unit.dart';

/// Formats and parses set weights. Weights are always stored in kilograms;
/// people type and read them in kilograms, or pounds with imperial units.
abstract final class WeightFormatter {
  /// The value for an input field, in kg or lb, up to two decimals:
  /// `80`, `82.5`, `176.37`.
  static String input(double? kilograms, PreferredUnit unit) =>
      kilograms == null ? '' : number(unit.toDisplayWeight(kilograms));

  /// Parses typed kg or lb into kilograms. Accepts a comma decimal. Returns
  /// null for blank or invalid input.
  static double? parse(String text, PreferredUnit unit) {
    final value = double.tryParse(text.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite) return null;
    return unit.toCanonicalWeight(value);
  }

  /// A short label with the unit: `80 kg`, `176.37 lb`.
  static String label(double kilograms, PreferredUnit unit) =>
      '${input(kilograms, unit)} ${unit.weightUnit}';

  /// Up to two decimals, without trailing zeros.
  static String number(double value) {
    final fixed = value.toStringAsFixed(2);
    return fixed.contains('.')
        ? fixed.replaceFirst(RegExp(r'\.?0+$'), '')
        : fixed;
  }
}
