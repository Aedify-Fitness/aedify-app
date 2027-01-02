import 'dart:convert';

import 'package:aedify/core/db/daos/exercise_dao.dart';
import 'package:aedify/core/db/daos/workout_session_dao.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:aedify/features/workout_builder/data/saved_workout_repository.dart';

class ListSavedWorkoutsUseCase {
  const ListSavedWorkoutsUseCase({
    required SavedWorkoutRepository savedWorkoutRepository,
    required ExerciseDao exerciseDao,
    WorkoutSessionDao? workoutSessionDao,
  }) : _savedWorkoutRepository = savedWorkoutRepository,
       _exerciseDao = exerciseDao,
       _workoutSessionDao = workoutSessionDao;

  static const int maxMuscleGroups = 3;

  final SavedWorkoutRepository _savedWorkoutRepository;
  final ExerciseDao _exerciseDao;
  final WorkoutSessionDao? _workoutSessionDao;

  Future<List<SavedWorkoutListItem>> execute() async {
    final aggregates = await _savedWorkoutRepository.listSavedWorkouts();

    final allExerciseIds = <int>{};
    for (final a in aggregates) {
      for (final e in a.exercises) {
        allExerciseIds.add(e.exerciseId);
      }
    }

    final modalityById = await _exerciseDao.getModalityByIds(
      allExerciseIds.toList(),
    );
    final musclesById = await _exerciseDao.getMuscleGroupsByIds(
      allExerciseIds.toList(),
    );
    final lastRunById = await _lastRuns(
      aggregates.map((a) => a.savedWorkout.id).toList(),
    );

    return aggregates.map((a) {
      final uniqueModalities = <String>{};
      for (final e in a.exercises) {
        final modality = modalityById[e.exerciseId];
        if (modality != null) {
          uniqueModalities.add(modality);
        }
      }
      return SavedWorkoutListItem(
        id: a.savedWorkout.id,
        name: a.savedWorkout.name,
        status: SavedWorkoutStatus.fromDb(a.savedWorkout.status),
        exerciseCount: a.exercises.length,
        updatedAt: a.savedWorkout.updatedAt,
        description: a.savedWorkout.description,
        estimatedDurationMinutes: a.savedWorkout.estimatedDurationMinutes,
        modalities: uniqueModalities.toList(),
        focus: _formatFocus(a.savedWorkout.goalTagsJson),
        isFavorite: a.savedWorkout.isFavorite,
        source: a.savedWorkout.source,
        trainingStyle: a.savedWorkout.trainingStyle,
        supersetCount: a.exercises
            .map((e) => e.supersetGroupId)
            .whereType<String>()
            .toSet()
            .length,
        muscleGroups: _topMuscles(
          a.exercises.map((e) => e.exerciseId),
          musclesById,
        ),
        lastRunAt: lastRunById[a.savedWorkout.id],
      );
    }).toList();
  }

  Future<Map<String, DateTime>> _lastRuns(List<String> ids) async {
    final dao = _workoutSessionDao;
    if (dao == null || ids.isEmpty) return const {};
    final sessions = await dao.getCompletedBySavedWorkoutIds(ids);
    final result = <String, DateTime>{};
    for (final session in sessions) {
      final id = session.savedWorkoutId;
      final at = session.completedAt;
      if (id == null || at == null) continue;
      final previous = result[id];
      if (previous == null || at.isAfter(previous)) result[id] = at;
    }
    return result;
  }

  List<String> _topMuscles(
    Iterable<int> exerciseIds,
    Map<int, List<String>> musclesById,
  ) {
    final counts = <String, int>{};
    for (final id in exerciseIds) {
      for (final muscle in musclesById[id] ?? const <String>[]) {
        counts[muscle] = (counts[muscle] ?? 0) + 1;
      }
    }
    final order = counts.keys.toList();
    final sorted = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        if (byCount != 0) return byCount;
        return order.indexOf(a.key).compareTo(order.indexOf(b.key));
      });
    return sorted.take(maxMuscleGroups).map((e) => e.key).toList();
  }

  String _formatFocus(String goalTagsJson) {
    try {
      final tags = (jsonDecode(goalTagsJson) as List).cast<String>();
      if (tags.isEmpty) return '';
      return tags.map((t) => t[0].toUpperCase() + t.substring(1)).join(' & ');
    } catch (_) {
      return '';
    }
  }
}
