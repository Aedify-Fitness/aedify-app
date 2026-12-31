import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Reminders about training, each switched on by itself (FR-10.2, FR-10.3).
/// Check-in reminders have their own page.
enum TrainingReminderType { workout, streak, deload, plateau }

/// What the user chose. Everything starts off.
@immutable
class TrainingReminderSettings {
  const TrainingReminderSettings({
    this.enabled = const {},
    this.minutes = defaultMinutes,
  });

  static const defaultMinutes = 8 * 60;

  final Set<TrainingReminderType> enabled;

  /// When workout reminders arrive, in minutes after midnight.
  final int minutes;

  TrainingReminderSettings copyWith({
    Set<TrainingReminderType>? enabled,
    int? minutes,
  }) => TrainingReminderSettings(
    enabled: enabled ?? this.enabled,
    minutes: minutes ?? this.minutes,
  );

  String encode() => jsonEncode({
    'enabled': [for (final type in enabled) type.name],
    'minutes': minutes,
  });

  /// Damaged or missing text means everything is off.
  static TrainingReminderSettings decode(String? text) {
    if (text == null) return const TrainingReminderSettings();
    try {
      final json = jsonDecode(text);
      if (json is! Map) return const TrainingReminderSettings();
      final names = json['enabled'];
      final minutes = json['minutes'];
      return TrainingReminderSettings(
        enabled: {
          for (final type in TrainingReminderType.values)
            if (names is List && names.contains(type.name)) type,
        },
        minutes:
            minutes is int && minutes >= 0 && minutes < Duration.minutesPerDay
            ? minutes
            : defaultMinutes,
      );
    } on FormatException {
      return const TrainingReminderSettings();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is TrainingReminderSettings &&
      setEquals(other.enabled, enabled) &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(Object.hashAllUnordered(enabled), minutes);
}

/// The training facts reminders are planned from. Days are UTC dates built
/// from local calendar dates.
class TrainingReminderContext {
  const TrainingReminderContext({
    this.workoutDays = const {},
    this.deloadStarts = const [],
    this.streak = 0,
    this.trainedToday = false,
    this.isRestDay = _never,
  });

  static bool _never(DateTime day) => false;

  /// Days from today on with a programme workout still to do.
  final Set<DateTime> workoutDays;

  /// First workout day of each coming deload week.
  final List<DateTime> deloadStarts;

  /// Workout days in a row, as Home shows it.
  final int streak;
  final bool trainedToday;
  final bool Function(DateTime day) isRestDay;
}

@immutable
class PlannedReminder {
  const PlannedReminder({required this.type, required this.at});

  final TrainingReminderType type;

  /// Local time.
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder && other.type == type && other.at == at;

  @override
  int get hashCode => Object.hash(type, at);

  @override
  String toString() => '${type.name} at $at';
}
