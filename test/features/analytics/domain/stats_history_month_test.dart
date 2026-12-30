import 'package:aedify/features/analytics/domain/stats_history_month.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:flutter_test/flutter_test.dart';

WorkoutHistoryListItem _item(String id, DateTime at) => WorkoutHistoryListItem(
  sessionId: id,
  name: id,
  source: SessionSource.standalone,
  completedAt: at,
  durationSeconds: null,
  exerciseCount: 1,
);

void main() {
  final items = [
    _item('a', DateTime(2026, 12, 1, 9)),
    _item('b', DateTime(2026, 12, 15, 18)),
    _item('c', DateTime(2026, 12, 15, 7)),
    _item('old', DateTime(2026, 10, 3, 9)),
  ];

  test('keeps the month newest first with its trained days', () {
    final month = StatsHistoryMonth.of(items, DateTime(2026, 12, 22));
    expect(month.month, DateTime(2026, 12));
    expect(month.workouts.map((item) => item.sessionId), ['b', 'c', 'a']);
    expect(month.trainedDays, {1, 15});
    expect(month.firstOn(15)!.sessionId, 'b');
    expect(month.firstOn(2), isNull);
  });

  test('lays the month out Monday first', () {
    // 1 December 2026 is a Tuesday.
    final december = StatsHistoryMonth.of(items, DateTime(2026, 12));
    expect(december.leadingBlanks, 1);
    expect(december.daysInMonth, 31);
    // 1 February 2027 is a Monday; 2027 is not a leap year.
    final february = StatsHistoryMonth.of(const [], DateTime(2027, 2, 10));
    expect(february.leadingBlanks, 0);
    expect(february.daysInMonth, 28);
  });

  test('finds the oldest month and steps across years', () {
    expect(
      StatsHistoryMonth.earliest(items, DateTime(2026, 12, 22)),
      DateTime(2026, 10),
    );
    expect(
      StatsHistoryMonth.earliest(const [], DateTime(2026, 12, 22)),
      DateTime(2026, 12),
    );
    expect(StatsHistoryMonth.shift(DateTime(2026, 12), 1), DateTime(2027));
    expect(StatsHistoryMonth.shift(DateTime(2026, 1), -1), DateTime(2025, 12));
  });
}
