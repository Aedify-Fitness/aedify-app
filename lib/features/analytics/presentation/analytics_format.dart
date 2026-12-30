import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/domain/analytics_insights.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/personal_record.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:intl/intl.dart';

/// Display-only conversion; canonical records and comparison values stay intact.
abstract final class AnalyticsFormat {
  static String compact(double value) => NumberFormat.compact().format(value);
  static String date(DateTime date) =>
      DateFormat.yMMMd().format(date.toLocal());
  static String shortDate(DateTime date) =>
      DateFormat.MMMd().format(date.toLocal());
  static String number(double value, {int digits = 1}) =>
      NumberFormat.decimalPatternDigits(decimalDigits: digits).format(value);
  static String weight(
    double? value,
    PreferredUnit unit, {
    bool volume = false,
  }) =>
      value == null || !value.isFinite || !unit.toDisplayWeight(value).isFinite
      ? AppStrings.onboardingReviewEmptyValue
      : '${number(unit.toDisplayWeight(value), digits: volume ? 0 : 1)} ${unit.weightUnit}${volume ? ' ${AnalyticsStrings.volumeUnit}' : ''}';
  static String recordValue(PersonalRecord record, PreferredUnit unit) =>
      switch (record.type) {
        PersonalRecordType.maxReps || PersonalRecordType.maxRepsAtWeight =>
          '${record.value} ${AnalyticsStrings.repsUnit}',
        PersonalRecordType.volume => weight(
          record.value.toDouble(),
          unit,
          volume: true,
        ),
        PersonalRecordType.maxWeight || PersonalRecordType.estimatedOneRepMax =>
          weight(record.value.toDouble(), unit),
      };
  static String recordTitle(PersonalRecord record, PreferredUnit unit) =>
      record.type == PersonalRecordType.maxRepsAtWeight
      ? AnalyticsStrings.repRecordAtLoad(
          number(unit.toDisplayWeight(record.comparisonWeightKg!)),
          unit.weightUnit,
        )
      : AnalyticsStrings.recordTitle(record.type);

  /// A body measurement in the user's saved units, split for styling.
  static ({String number, String unit}) measurement(
    BodyMetric metric,
    double value,
    PreferredUnit unit,
  ) => metric.isPercent
      ? (number: number(value), unit: AnalyticsStrings.percentUnit)
      : metric.isWeight
      ? (number: number(unit.toDisplayWeight(value)), unit: unit.weightUnit)
      : (number: number(unit.toDisplayHeight(value)), unit: unit.heightUnit);

  static String measurementText(
    BodyMetric metric,
    double value,
    PreferredUnit unit,
  ) {
    final parts = measurement(metric, value, unit);
    return '${parts.number} ${parts.unit}';
  }

  /// Signed change in display units, e.g. "+1.2 kg" or "−2.7 kg".
  static String measurementChange(
    BodyMetric metric,
    double change,
    PreferredUnit unit,
  ) {
    final parts = measurement(metric, change.abs(), unit);
    final sign = change > 0
        ? '+'
        : change < 0
        ? '−'
        : '';
    return '$sign${parts.number} ${parts.unit}';
  }

  /// Signed weight change, e.g. "+9 kg" or "−2.5 kg".
  static String weightChange(double changeKg, PreferredUnit unit) {
    final sign = changeKg > 0
        ? '+'
        : changeKg < 0
        ? '−'
        : '';
    return '$sign${weight(changeKg.abs(), unit)}';
  }

  /// Volume in whole tonnes or thousands of pounds for tiles ("154 t").
  static String volumeTotal(double? kgReps, PreferredUnit unit) {
    if (kgReps == null || !kgReps.isFinite) {
      return AppStrings.onboardingReviewEmptyValue;
    }
    final display = unit.toDisplayWeight(kgReps);
    if (unit == PreferredUnit.metric) {
      final tonnes = display / 1000;
      return '${number(tonnes, digits: tonnes < 10 ? 1 : 0)} ${StatsStrings.tonnes}';
    }
    return '${NumberFormat.compact().format(display)} ${unit.weightUnit}';
  }

  /// "1:35" for 95 seconds.
  static String clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  static String month(DateTime date) => DateFormat.MMM().format(date.toLocal());
  static String dayMonth(DateTime date) =>
      DateFormat('d MMM').format(date.toLocal());
  static String weekdayShort(DateTime date) =>
      DateFormat.E().format(date.toLocal()).toUpperCase();
  static String dayOfMonth(DateTime date) =>
      DateFormat.d().format(date.toLocal());

  /// Today / Yesterday / weekday within the last week / "14 Dec".
  static String relativeDay(DateTime date, DateTime now) {
    final local = date.toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final days = today.difference(day).inDays;
    if (days == 0) return StatsStrings.today;
    if (days == 1) return StatsStrings.yesterday;
    if (days > 1 && days < DateTime.daysPerWeek) {
      return '${DateFormat.E().format(local)} ${dayOfMonth(local)} ${month(local)}';
    }
    return dayMonth(local);
  }

  /// Record value for the records strip: estimated maxes in weight, set
  /// records as "130 × 5" (display weight × reps) when the set is known.
  static String recordCardValue(
    PersonalRecord record,
    PreferredUnit unit, {
    ({double weightKg, int reps})? set,
  }) => switch (record.type) {
    PersonalRecordType.estimatedOneRepMax => recordValue(record, unit),
    _ when set != null && set.weightKg > 0 => StatsStrings.recordCardValue(
      NumberFormat('#,##0.##').format(unit.toDisplayWeight(set.weightKg)),
      set.reps,
    ),
    _ => recordValue(record, unit),
  };

  static String range(AnalyticsRange range) => switch (range) {
    AnalyticsRange.fourWeeks => AnalyticsStrings.fourWeeks,
    AnalyticsRange.twelveWeeks => AnalyticsStrings.twelveWeeks,
    AnalyticsRange.allTime => AnalyticsStrings.allTime,
  };
}
