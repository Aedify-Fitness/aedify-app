import 'package:aedify/shared/domain/saved_workout_status.dart';

class SavedWorkoutListItem {
  const SavedWorkoutListItem({
    required this.id,
    required this.name,
    required this.status,
    required this.exerciseCount,
    required this.updatedAt,
    required this.modalities,
    required this.focus,
    this.description,
    this.estimatedDurationMinutes,
    this.isFavorite = false,
    this.supersetCount = 0,
    this.muscleGroups = const [],
    this.lastRunAt,
    this.source,
    this.trainingStyle,
  });

  final String id;
  final String name;
  final SavedWorkoutStatus status;
  final int exerciseCount;
  final DateTime updatedAt;
  final List<String> modalities;
  final String focus;
  final String? description;
  final int? estimatedDurationMinutes;

  /// Local-only star the user set from the saved workouts list.
  final bool isFavorite;

  /// Number of distinct superset groups in the workout.
  final int supersetCount;

  /// Most-trained muscle groups, most frequent first.
  final List<String> muscleGroups;

  /// When a session started from this workout last completed.
  final DateTime? lastRunAt;

  /// Stored origin, such as AI-generated.
  final String? source;

  /// Stored style of an AI-generated workout, such as powerbuilding.
  final String? trainingStyle;

  bool get isArchived => status == SavedWorkoutStatus.archived;
}
