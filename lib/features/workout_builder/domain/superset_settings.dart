import 'package:aedify/features/workout_builder/domain/workout_builder_exercise_draft.dart';
import 'package:aedify/shared/domain/set_type.dart';

/// Round count and rests for a superset, as set on the Make superset page.
class SupersetSettings {
  const SupersetSettings({
    required this.rounds,
    this.restBetweenSeconds,
    this.restAfterRoundSeconds,
  });

  static const int defaultRounds = 3;
  static const int defaultRestAfterRoundSeconds = 90;
  static const int defaultRestBetweenSeconds = 0;
  static const int maxRounds = 10;

  static const defaults = SupersetSettings(
    rounds: defaultRounds,
    restBetweenSeconds: defaultRestBetweenSeconds,
    restAfterRoundSeconds: defaultRestAfterRoundSeconds,
  );

  /// Reads the settings back from a superset's [members], in order: rounds
  /// is the most working sets any member has; a rest is null when mixed.
  factory SupersetSettings.fromMembers(
    List<WorkoutBuilderExerciseDraft> members,
  ) {
    int? uniform(Iterable<WorkoutBuilderExerciseDraft> group) {
      final rests = {
        for (final e in group)
          for (final s in e.sets)
            if (s.setType != SetType.warmup) s.restSeconds,
      };
      return rests.length == 1 ? rests.single : null;
    }

    final rounds = members
        .map((e) => e.sets.where((s) => s.setType != SetType.warmup).length)
        .fold<int>(0, (a, b) => a > b ? a : b);
    return SupersetSettings(
      rounds: rounds,
      restBetweenSeconds: members.length > 1
          ? uniform(members.take(members.length - 1))
          : null,
      restAfterRoundSeconds: members.isEmpty ? null : uniform([members.last]),
    );
  }

  /// Working sets each linked exercise does.
  final int rounds;

  /// Rest after each exercise except the last; null when mixed.
  final int? restBetweenSeconds;

  /// Rest after the last exercise of each round; null when mixed.
  final int? restAfterRoundSeconds;

  SupersetSettings copyWith({
    int? rounds,
    int? restBetweenSeconds,
    int? restAfterRoundSeconds,
  }) => SupersetSettings(
    rounds: rounds ?? this.rounds,
    restBetweenSeconds: restBetweenSeconds ?? this.restBetweenSeconds,
    restAfterRoundSeconds: restAfterRoundSeconds ?? this.restAfterRoundSeconds,
  );

  @override
  bool operator ==(Object other) =>
      other is SupersetSettings &&
      other.rounds == rounds &&
      other.restBetweenSeconds == restBetweenSeconds &&
      other.restAfterRoundSeconds == restAfterRoundSeconds;

  @override
  int get hashCode =>
      Object.hash(rounds, restBetweenSeconds, restAfterRoundSeconds);
}
