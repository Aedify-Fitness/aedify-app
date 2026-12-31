/// Rounds kilograms to half a kilo, the smallest step the app plans with.
abstract final class LoadRounding {
  static const _steps = 2;

  /// Guards against `39.99999` where the sum is really `40`.
  static const _tolerance = 1e-6;

  static double nearest(double kilograms) =>
      (kilograms * _steps).round() / _steps;

  /// Never heavier than asked, so warm-ups stay under their limit.
  static double down(double kilograms) =>
      (kilograms * _steps + _tolerance).floor() / _steps;
}
