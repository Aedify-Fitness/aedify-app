import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/rpe_load_estimator.dart';
import 'package:aedify/shared/domain/set_type.dart';

/// Estimates a warm-up weight from the heaviest working set (FR-4.13).
///
/// Warm-ups climb evenly from 30% to 70% of the working weight, the middle of
/// the PRD §9.8.6 bands, so none passes the 80% limit.
abstract final class WarmupLoadEstimator {
  static double _share(int position, int count) => switch (count) {
    1 => 0.5,
    2 => position == 0 ? 0.4 : 0.7,
    _ => 0.3 + 0.4 * position / (count - 1),
  };

  /// Null when [setId] isn't a warm-up or no working set has a weight.
  static double? estimate(
    List<SetPrescriptionDraft> sets,
    String setId,
    PreferredUnit unit,
  ) {
    final warmups = [
      for (final set in sets)
        if (set.setType == SetType.warmup) set.id,
    ];
    final position = warmups.indexOf(setId);
    if (position < 0) return null;
    final working = sets
        .where((set) => set.setType == SetType.working)
        .map((set) => set.prescribedWeightKg ?? 0)
        .fold<double>(0, (best, kg) => kg > best ? kg : best);
    if (working <= 0) return null;
    final step = unit.isImperial
        ? RpeLoadEstimator.incrementLb
        : RpeLoadEstimator.incrementKg;
    final target = unit.toDisplayWeight(
      working * _share(position, warmups.length),
    );
    // Rounded down to a loadable step; very light loads keep one decimal.
    final rounded = target < step
        ? (target * 10).floorToDouble() / 10
        : (target / step + 1e-6).floorToDouble() * step;
    return rounded <= 0 ? null : unit.toCanonicalWeight(rounded);
  }
}
