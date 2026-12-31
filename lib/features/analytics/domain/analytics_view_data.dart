import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/analytics/domain/estimated_one_rep_max.dart';
import 'package:aedify/features/analytics/domain/personal_record.dart';

enum AnalyticsRange { fourWeeks, twelveWeeks, allTime }

/// Canonical metric chart points, converted only in presentation.
class AnalyticsChartPoint {
  const AnalyticsChartPoint(
    this.date,
    this.value, {
    this.isUserEnteredMax = false,
  });
  final bool isUserEnteredMax;
  final DateTime date;
  final double value;
}

class AnalyticsExerciseSummary {
  const AnalyticsExerciseSummary({
    required this.id,
    required this.name,
    required this.sessions,
    required this.sets,
    required this.latest,
    this.strength = const [],
  });
  final int id;
  final String name;
  final int sessions;
  final int sets;
  final DateTime latest;

  /// Best reliable estimated 1RM per session in the range, oldest first.
  final List<AnalyticsChartPoint> strength;

  AnalyticsStrengthChange get strengthChange =>
      AnalyticsStrengthChange.from(strength);
}

enum AnalyticsStrengthDirection { single, rising, flat, falling }

/// How a per-session estimated-1RM series moved across the range.
///
/// Rising: the last point is a new high above every earlier point. Falling:
/// the last point is below the first. Otherwise flat, measured from the day
/// the earlier best was first reached.
class AnalyticsStrengthChange {
  const AnalyticsStrengthChange({
    required this.direction,
    this.deltaKg,
    this.flatWeeks = 0,
  });

  factory AnalyticsStrengthChange.from(List<AnalyticsChartPoint> points) {
    if (points.length < 2) {
      return const AnalyticsStrengthChange(
        direction: AnalyticsStrengthDirection.single,
      );
    }
    final first = points.first.value;
    final last = points.last.value;
    // Best before the latest point; the first time it was reached wins ties.
    var best = points.first;
    for (final point in points.take(points.length - 1)) {
      if (point.value > best.value) best = point;
    }
    if (last > best.value) {
      return AnalyticsStrengthChange(
        direction: AnalyticsStrengthDirection.rising,
        deltaKg: last - first,
      );
    }
    if (last < first) {
      return AnalyticsStrengthChange(
        direction: AnalyticsStrengthDirection.falling,
        deltaKg: last - first,
      );
    }
    final days = points.last.date.difference(best.date).inDays;
    return AnalyticsStrengthChange(
      direction: AnalyticsStrengthDirection.flat,
      deltaKg: 0,
      flatWeeks: days <= 0 ? 1 : (days / DateTime.daysPerWeek).ceil(),
    );
  }

  final AnalyticsStrengthDirection direction;
  final double? deltaKg;
  final int flatWeeks;
}

/// Working-set totals for one completed session in the range.
class AnalyticsSessionSummary {
  const AnalyticsSessionSummary({
    required this.workingSets,
    required this.volumeKg,
    required this.hasRecord,
  });
  final int workingSets;

  /// kg × reps of weighted working sets; null when none were weighted.
  final double? volumeKg;

  /// Whether the session set a new (non-baseline) personal record.
  final bool hasRecord;
}

/// Prepared screen evidence; UI does not aggregate logs or call infrastructure.
class AnalyticsViewData {
  AnalyticsViewData({
    required this.sessions,
    required this.workingSets,
    required this.volumeKgReps,
    required this.currentWeekVolume,
    required this.previousWeekVolume,
    required this.hasAnyHistory,
    required this.records,
    required this.estimates,
    required Map<int, String> exerciseNames,
    this.weekChangePercent,
    required Iterable<AnalyticsChartPoint> weeklyVolume,
    required Iterable<AnalyticsChartPoint> strengthTrend,
    required Iterable<AnalyticsChartPoint> sessionVolume,
    required Iterable<AnalyticsExerciseSummary> exercises,
    Map<String, AnalyticsSessionSummary> sessionSummaries = const {},
    Map<int, double> bestEstimatedMaxKg = const {},
    Map<String, ({double weightKg, int reps})> recordSets = const {},
    Set<DateTime> deloadWeeks = const {},
    Map<BodymapBucket, int> muscleSets = const {},
  }) : muscleSets = Map.unmodifiable(muscleSets),
       recordSets = Map.unmodifiable(recordSets),
       deloadWeeks = Set.unmodifiable(deloadWeeks),
       sessionSummaries = Map.unmodifiable(sessionSummaries),
       bestEstimatedMaxKg = Map.unmodifiable(bestEstimatedMaxKg),
       weeklyVolume = List.unmodifiable(weeklyVolume),
       strengthTrend = List.unmodifiable(strengthTrend),
       sessionVolume = List.unmodifiable(sessionVolume),
       exercises = List.unmodifiable(exercises),
       exerciseNames = Map.unmodifiable(exerciseNames),
       recentRecords = List.unmodifiable(
         records.history
             .where((record) => !record.isBaseline)
             .toList()
             .reversed,
       );
  final int sessions;
  final int workingSets;
  final double? volumeKgReps;
  final double? currentWeekVolume;
  final double? previousWeekVolume;
  final bool hasAnyHistory;
  final List<AnalyticsChartPoint> weeklyVolume;
  final List<AnalyticsChartPoint> strengthTrend;
  final List<AnalyticsChartPoint> sessionVolume;
  final List<AnalyticsExerciseSummary> exercises;
  final PersonalRecordSummary records;
  final EstimatedOneRepMaxSummary estimates;
  final Map<int, String> exerciseNames;
  final List<PersonalRecord> recentRecords;
  final double? weekChangePercent;

  /// Working sets per muscle in the visible range.
  final Map<BodymapBucket, int> muscleSets;

  /// Per-session totals for visible sessions, keyed by session id.
  final Map<String, AnalyticsSessionSummary> sessionSummaries;

  /// Week starts (as in [weeklyVolume]) with sets logged in a deload week.
  final Set<DateTime> deloadWeeks;

  /// Weight and reps of the set behind each recent record, by set log id.
  final Map<String, ({double weightKg, int reps})> recordSets;

  /// Current all-time estimated-1RM record per exercise id, in kg.
  final Map<int, double> bestEstimatedMaxKg;
}
