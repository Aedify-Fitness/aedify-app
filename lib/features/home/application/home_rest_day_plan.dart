import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:aedify/shared/domain/training_day.dart';

/// Says whether a past calendar day was a planned rest day, so the streak
/// can pass over it.
///
/// With an active programme, its schedule decides. The programme moves on by
/// completion, not by date: each completed or skipped programme workout pins
/// its slot to the day it happened, and later days walk forward one slot a
/// day until they reach the next workout not yet done. Days on empty slots
/// are rest; once the walk reaches that next workout, days without it are
/// missed workout days. This matches [TodayWorkoutResolver]. The day a
/// workout is skipped is never rest: see [isSkipDay].
///
/// Before the programme's first pinned workout, after its last slot, or with
/// no programme, the training days picked in the profile decide: other
/// weekdays are rest. With no days picked, no day is a rest day.
///
/// Days are UTC dates built from local calendar dates.
class HomeRestDayPlan {
  HomeRestDayPlan._({
    required Set<TrainingDay> trainingDays,
    List<_Pin> pins = const [],
    Map<int, String> slots = const {},
    Map<String, DateTime> doneOn = const {},
    int totalSlots = 0,
  }) : _trainingDays = trainingDays,
       _pins = pins,
       _slots = slots,
       _doneOn = doneOn,
       _totalSlots = totalSlots;

  /// Rest days from the profile's training days alone.
  factory HomeRestDayPlan.weekdays(Iterable<TrainingDay> trainingDays) =>
      HomeRestDayPlan._(trainingDays: trainingDays.toSet());

  /// Rest days from the active programme, falling back to [trainingDays].
  factory HomeRestDayPlan.programme({
    required ProgrammeAggregate aggregate,
    required TodayWorkoutResolution resolution,
    required Iterable<TrainingDay> trainingDays,
  }) {
    final weekLimit = aggregate.program.weeksTotal ?? aggregate.weeks.length;
    final weeks =
        aggregate.weeks.where((week) => week.weekNumber <= weekLimit).toList()
          ..sort((a, b) => a.weekNumber.compareTo(b.weekNumber));
    final slots = <int, String>{};
    for (var w = 0; w < weeks.length; w++) {
      for (final workout in aggregate.workouts) {
        final day = workout.scheduledDayIndex;
        if (workout.programWeekId != weeks[w].id ||
            workout.status == 'removed' ||
            day == null ||
            day < 0 ||
            day >= DateTime.daysPerWeek) {
          continue;
        }
        slots.putIfAbsent(w * DateTime.daysPerWeek + day, () => workout.id);
      }
    }
    final slotOf = {for (final e in slots.entries) e.value: e.key};
    final doneOn = <String, DateTime>{};
    final pins = <_Pin>[];
    void addPins(Map<String, DateTime> times, {required bool skipped}) {
      for (final entry in times.entries) {
        final slot = slotOf[entry.key];
        if (slot == null) continue;
        final at = entry.value;
        final date = dateOf(at);
        final earlier = doneOn[entry.key];
        if (earlier == null || date.isBefore(earlier)) {
          doneOn[entry.key] = date;
        }
        pins.add(_Pin(slot: slot, at: at, date: date, skipped: skipped));
      }
    }

    addPins(resolution.completedAtByWorkoutId, skipped: false);
    addPins(resolution.skippedAtByWorkoutId, skipped: true);
    pins.sort((a, b) => a.at.compareTo(b.at));
    return HomeRestDayPlan._(
      trainingDays: trainingDays.toSet(),
      pins: pins,
      slots: slots,
      doneOn: doneOn,
      totalSlots: weeks.length * DateTime.daysPerWeek,
    );
  }

  final Set<TrainingDay> _trainingDays;
  final List<_Pin> _pins;
  final Map<int, String> _slots;
  final Map<String, DateTime> _doneOn;
  final int _totalSlots;

  /// The local calendar date of [value], as a UTC date.
  static DateTime dateOf(DateTime value) {
    final local = value.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }

  bool isRest(DateTime day) {
    _Pin? pin;
    for (final candidate in _pins) {
      if (candidate.date.isAfter(day)) break;
      pin = candidate;
    }
    if (pin == null) return _weekdayRest(day);
    if (pin.date == day) return false;

    final slot = pin.slot + day.difference(pin.date).inDays;
    if (slot >= _totalSlots) return _weekdayRest(day);
    for (var next = pin.slot + 1; next <= slot; next++) {
      final workoutId = _slots[next];
      if (workoutId == null) continue;
      final done = _doneOn[workoutId];
      // The programme waits on a workout not done by this day.
      if (done == null || done.isAfter(day)) return false;
    }
    return true;
  }

  /// Whether a programme workout was skipped on [day]. A skip ends the
  /// streak there; a workout done the same day still counts.
  bool isSkipDay(DateTime day) =>
      _pins.any((pin) => pin.skipped && pin.date == day);

  bool _weekdayRest(DateTime day) {
    if (_trainingDays.isEmpty) return false;
    return !_trainingDays.contains(TrainingDay.values[day.weekday - 1]);
  }
}

class _Pin {
  const _Pin({
    required this.slot,
    required this.at,
    required this.date,
    required this.skipped,
  });

  final int slot;
  final DateTime at;
  final DateTime date;
  final bool skipped;
}
