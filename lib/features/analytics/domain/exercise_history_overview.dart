import 'package:aedify/features/analytics/domain/estimated_one_rep_max_service.dart';
import 'package:aedify/features/lift_log/domain/exercise_history_session.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/set_type.dart';

/// Time windows offered on one exercise's history page.
enum ExerciseHistoryRange {
  oneMonth(1),
  threeMonths(3),
  sixMonths(6),
  allTime(null);

  const ExerciseHistoryRange(this.months);

  /// Months covered, or null for all time.
  final int? months;

  /// First moment inside the window ending at [now], or null for all time.
  DateTime? start(DateTime now) {
    final m = months;
    if (m == null) return null;
    final local = now.toLocal();
    return DateTime(local.year, local.month - m, local.day);
  }
}

/// One logged working set, in canonical kg.
class ExerciseHistorySetSummary {
  const ExerciseHistorySetSummary({
    this.weightKg,
    this.reps,
    this.durationSeconds,
    this.distanceMeters,
  });

  final double? weightKg;
  final int? reps;
  final int? durationSeconds;
  final double? distanceMeters;

  bool get isWeighted => (weightKg ?? 0) > 0 && (reps ?? 0) > 0;

  bool get hasDistance => (distanceMeters ?? 0) > 0;

  /// Seconds per metre when both distance and time were logged.
  double? get secondsPerMetre => hasDistance && (durationSeconds ?? 0) > 0
      ? durationSeconds! / distanceMeters!
      : null;
}

/// A completed session's working sets for one exercise.
class ExerciseHistorySessionSummary {
  const ExerciseHistorySessionSummary({
    required this.sessionId,
    required this.completedAt,
    required this.sets,
    required this.bestEstimatedMaxKg,
    required this.topSetKg,
    required this.volumeKg,
    this.totalDistanceMeters,
    this.longestSetMeters,
    this.bestSecondsPerMetre,
  });

  final String sessionId;
  final DateTime completedAt;
  final List<ExerciseHistorySetSummary> sets;

  /// Best standard-confidence Epley estimate (1–10 reps), if any.
  final double? bestEstimatedMaxKg;

  /// Heaviest weighted working set, if any.
  final double? topSetKg;

  /// Sum of kg × reps over weighted working sets; null when none.
  final double? volumeKg;

  /// Sum of working-set distances; null when none.
  final double? totalDistanceMeters;

  /// Longest single working set; null when none.
  final double? longestSetMeters;

  /// Fastest pace among sets with both distance and time; null when none.
  final double? bestSecondsPerMetre;
}

/// A best performance and when it happened.
class ExerciseHistoryBest {
  const ExerciseHistoryBest({
    required this.date,
    this.valueKg,
    this.weightKg,
    this.reps,
    this.distanceMeters,
    this.secondsPerMetre,
  });

  final DateTime date;

  /// e1RM or volume, in kg.
  final double? valueKg;
  final double? weightKg;
  final int? reps;
  final double? distanceMeters;
  final double? secondsPerMetre;
}

/// Everything one exercise's history page shows for a range.
///
/// Built from completed working sets only; warm-ups and skipped sets never
/// count. Sessions are newest first; chart points are oldest first.
class ExerciseHistoryOverview {
  const ExerciseHistoryOverview({
    required this.sessions,
    this.bestEstimatedMax,
    this.heaviestSet,
    this.mostReps,
    this.bestVolume,
    this.longestSet,
    this.longestSession,
    this.bestPace,
  });

  factory ExerciseHistoryOverview.from(
    Iterable<ExerciseHistorySession> history, {
    required ExerciseHistoryRange range,
    required DateTime now,
  }) {
    final from = range.start(now);
    final sessions = <ExerciseHistorySessionSummary>[];
    for (final session in history) {
      if (from != null && session.completedAt.isBefore(from)) continue;
      final summary = _summarize(session);
      if (summary != null) sessions.add(summary);
    }
    sessions.sort((a, b) => b.completedAt.compareTo(a.completedAt));

    ExerciseHistoryBest? e1rm;
    ExerciseHistoryBest? heaviest;
    ExerciseHistoryBest? mostReps;
    ExerciseHistoryBest? volume;
    ExerciseHistoryBest? longestSet;
    ExerciseHistoryBest? longestSession;
    ExerciseHistoryBest? bestPace;
    // Oldest first so ties keep the earliest date.
    for (final session in sessions.reversed) {
      final date = session.completedAt;
      final est = session.bestEstimatedMaxKg;
      if (est != null && est > (e1rm?.valueKg ?? 0)) {
        e1rm = ExerciseHistoryBest(date: date, valueKg: est);
      }
      final vol = session.volumeKg;
      if (vol != null && vol > (volume?.valueKg ?? 0)) {
        volume = ExerciseHistoryBest(date: date, valueKg: vol);
      }
      final total = session.totalDistanceMeters;
      if (total != null && total > (longestSession?.distanceMeters ?? 0)) {
        longestSession = ExerciseHistoryBest(date: date, distanceMeters: total);
      }
      final longest = session.longestSetMeters;
      if (longest != null && longest > (longestSet?.distanceMeters ?? 0)) {
        longestSet = ExerciseHistoryBest(date: date, distanceMeters: longest);
      }
      final pace = session.bestSecondsPerMetre;
      if (pace != null &&
          (bestPace == null || pace < bestPace.secondsPerMetre!)) {
        bestPace = ExerciseHistoryBest(date: date, secondsPerMetre: pace);
      }
      for (final set in session.sets) {
        final reps = set.reps ?? 0;
        final weight = set.weightKg ?? 0;
        if (set.isWeighted &&
            (weight > (heaviest?.weightKg ?? 0) ||
                (weight == heaviest?.weightKg && reps > heaviest!.reps!))) {
          heaviest = ExerciseHistoryBest(
            date: date,
            weightKg: weight,
            reps: reps,
          );
        }
        if (reps > 0 &&
            (reps > (mostReps?.reps ?? 0) ||
                (reps == mostReps?.reps &&
                    weight > (mostReps?.weightKg ?? 0)))) {
          mostReps = ExerciseHistoryBest(
            date: date,
            weightKg: weight > 0 ? weight : null,
            reps: reps,
          );
        }
      }
    }
    return ExerciseHistoryOverview(
      sessions: List.unmodifiable(sessions),
      bestEstimatedMax: e1rm,
      heaviestSet: heaviest,
      mostReps: mostReps,
      bestVolume: volume,
      longestSet: longestSet,
      longestSession: longestSession,
      bestPace: bestPace,
    );
  }

  final List<ExerciseHistorySessionSummary> sessions;
  final ExerciseHistoryBest? bestEstimatedMax;
  final ExerciseHistoryBest? heaviestSet;
  final ExerciseHistoryBest? mostReps;
  final ExerciseHistoryBest? bestVolume;

  /// Longest single distance set in the range.
  final ExerciseHistoryBest? longestSet;

  /// Most distance in one session in the range.
  final ExerciseHistoryBest? longestSession;

  /// Fastest pace in the range (lowest seconds per metre).
  final ExerciseHistoryBest? bestPace;

  /// Distance across every session in the range; null when none.
  double? get totalDistanceMeters {
    final totals = sessions.map((s) => s.totalDistanceMeters).nonNulls;
    return totals.isEmpty ? null : totals.fold<double>(0, (a, b) => a + b);
  }

  /// e1RM per session, oldest first, in kg.
  List<({DateTime date, double value})> get estimatedMaxTrend => [
    for (final s in sessions.reversed)
      if (s.bestEstimatedMaxKg != null)
        (date: s.completedAt, value: s.bestEstimatedMaxKg!),
  ];

  /// Heaviest set per session, oldest first, in kg.
  List<({DateTime date, double value})> get topSetTrend => [
    for (final s in sessions.reversed)
      if (s.topSetKg != null) (date: s.completedAt, value: s.topSetKg!),
  ];

  /// Distance per session, oldest first, in metres.
  List<({DateTime date, double value})> get totalDistanceTrend => [
    for (final s in sessions.reversed)
      if (s.totalDistanceMeters != null)
        (date: s.completedAt, value: s.totalDistanceMeters!),
  ];

  /// Longest set per session, oldest first, in metres.
  List<({DateTime date, double value})> get longestSetTrend => [
    for (final s in sessions.reversed)
      if (s.longestSetMeters != null)
        (date: s.completedAt, value: s.longestSetMeters!),
  ];

  static ExerciseHistorySessionSummary? _summarize(
    ExerciseHistorySession session,
  ) {
    final sets = <ExerciseHistorySetSummary>[];
    double? best;
    double? top;
    double? volume;
    double? distance;
    double? longest;
    double? pace;
    for (final exercise in session.exercises) {
      for (final set in exercise.sets) {
        if (!_isWorking(set)) continue;
        final summary = ExerciseHistorySetSummary(
          weightKg: set.actualWeightKg,
          reps: set.actualReps,
          durationSeconds: set.actualDurationSeconds,
          distanceMeters: set.actualDistanceMeters,
        );
        sets.add(summary);
        if (summary.hasDistance) {
          final metres = summary.distanceMeters!;
          distance = (distance ?? 0) + metres;
          longest = longest == null || metres > longest ? metres : longest;
          final setPace = summary.secondsPerMetre;
          if (setPace != null && (pace == null || setPace < pace)) {
            pace = setPace;
          }
        }
        if (!summary.isWeighted) continue;
        final weight = summary.weightKg!;
        final reps = summary.reps!;
        top = top == null || weight > top ? weight : top;
        volume = (volume ?? 0) + weight * reps;
        if (set.resolvedLoggingType == ExerciseLoggingType.repsWeight &&
            reps <= EstimatedOneRepMaxService.maximumReliableReps) {
          final estimate = epley(weight, reps);
          best = best == null || estimate > best ? estimate : best;
        }
      }
    }
    if (sets.isEmpty) return null;
    return ExerciseHistorySessionSummary(
      sessionId: session.sessionId,
      completedAt: session.completedAt,
      sets: List.unmodifiable(sets),
      bestEstimatedMaxKg: best,
      topSetKg: top,
      volumeKg: volume,
      totalDistanceMeters: distance,
      longestSetMeters: longest,
      bestSecondsPerMetre: pace,
    );
  }

  static bool _isWorking(WorkoutHistorySetItem set) =>
      set.setType == SetType.working && !set.skipped && set.hasCompletedLog;

  /// The same Epley formula analytics uses: weight × (1 + reps / 30).
  static double epley(double weightKg, int reps) => weightKg * (1 + reps / 30);
}
