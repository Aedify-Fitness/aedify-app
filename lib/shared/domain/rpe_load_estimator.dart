import 'package:aedify/shared/domain/preferred_unit.dart';

/// A suggestion-only RPE-adjusted Epley heuristic. This does not define the
/// application's analytics e1RM, PR or progression calculations.
abstract final class RpeLoadEstimator {
  static const minimumRpe = 6.0;
  static const maximumReps = 10;
  static const incrementKg = 2.5;

  /// Imperial suggestions round down to 5 lb, a pair of the smallest
  /// common plates.
  static const incrementLb = 5.0;

  static bool validTarget(int reps, double rpe) =>
      reps >= 1 &&
      reps <= maximumReps &&
      rpe.isFinite &&
      rpe >= minimumRpe &&
      rpe <= 10;

  static double? strengthEstimate(double weightKg, int reps, double rpe) {
    if (!weightKg.isFinite || weightKg <= 0 || !validTarget(reps, rpe)) {
      return null;
    }
    final value = weightKg * _factor(reps, rpe);
    return value.isFinite ? value : null;
  }

  static double? rawLoad(double strengthKg, int reps, double rpe) {
    if (!strengthKg.isFinite || strengthKg <= 0 || !validTarget(reps, rpe)) {
      return null;
    }
    final raw = strengthKg / _factor(reps, rpe);
    if (!raw.isFinite || raw <= 0) return null;
    return raw;
  }

  /// The suggested load in kilograms, rounded down to the plate step of
  /// [unit]: 2.5 kg, or 5 lb with imperial units.
  static double? load(
    double strengthKg,
    int reps,
    double rpe, {
    PreferredUnit unit = PreferredUnit.metric,
  }) {
    final raw = rawLoad(strengthKg, reps, rpe);
    if (raw == null) return null;
    final display = unit.toDisplayWeight(raw);
    final increment = unit.isImperial ? incrementLb : incrementKg;
    // Do not round up past the model's estimate. Small loads remain usable.
    final rounded = display < increment
        ? (display * 10).floorToDouble() / 10
        : (display / increment).floorToDouble() * increment;
    return unit.isImperial ? unit.toCanonicalWeight(rounded) : rounded;
  }

  static double _factor(int reps, double rpe) =>
      reps == 1 && rpe == 10 ? 1 : 1 + (reps + 10 - rpe) / 30;
}
