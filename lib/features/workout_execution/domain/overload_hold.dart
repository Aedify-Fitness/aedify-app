import 'package:flutter/foundation.dart';

/// One finished working set from an earlier session of the same programme.
@immutable
class PastWorkingSet {
  const PastWorkingSet({
    required this.sessionId,
    required this.targetReps,
    required this.actualReps,
    required this.weightKg,
  });

  final String sessionId;

  /// The fewest reps that counted as hitting the target.
  final int targetReps;
  final int actualReps;

  /// The planned weight, or the weight used when none was planned.
  final double weightKg;

  bool get missed => actualReps < targetReps;
}

/// Pauses overload after missed reps (FR-3.5.4): the next session keeps the
/// last weight instead of the planned increase.
abstract final class OverloadHold {
  /// The weight to use for a planned working set. [history] is newest first.
  ///
  /// Only sets with the same or an easier rep target are compared, so a
  /// missed set of ten never holds back a planned heavy triple.
  static double? weightFor({
    required double? plannedKg,
    required int? targetReps,
    required List<PastWorkingSet> history,
  }) {
    if (plannedKg == null || targetReps == null) return plannedKg;
    final comparable = history.where((set) => set.targetReps <= targetReps);
    final latest = comparable.firstOrNull?.sessionId;
    if (latest == null) return plannedKg;
    final last = comparable.where((set) => set.sessionId == latest);
    if (!last.any((set) => set.missed)) return plannedKg;
    final held = last
        .map((set) => set.weightKg)
        .reduce((a, b) => a > b ? a : b);
    return plannedKg > held ? held : plannedKg;
  }
}
