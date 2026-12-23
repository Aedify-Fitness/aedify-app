class UnitConversion {
  const UnitConversion._();

  static double kilogramsToPounds(double kilograms) {
    return kilograms / 0.45359237;
  }

  static double poundsToKilograms(double pounds) {
    return pounds * 0.45359237;
  }

  static double centimetresToInches(double centimetres) {
    return centimetres / 2.54;
  }

  static double inchesToCentimetres(double inches) {
    return inches * 2.54;
  }

  static const metresPerYard = 0.9144;
  static const metresPerKilometre = 1000.0;
  static const metresPerMile = 1609.344;

  static double metresToYards(double metres) => metres / metresPerYard;

  static double yardsToMetres(double yards) => yards * metresPerYard;

  static double formatSafe(double value, {int fractionDigits = 1}) {
    return double.parse(value.toStringAsFixed(fractionDigits));
  }
}
