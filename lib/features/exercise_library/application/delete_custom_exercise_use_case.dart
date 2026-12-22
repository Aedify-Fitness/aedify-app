import 'dart:async';

import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/features/exercise_library/data/custom_exercise_media_store.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';

/// Deletes a custom exercise, then its on-device demo media.
class DeleteCustomExerciseUseCase {
  static final _logger = AppLogger(name: 'DeleteCustomExerciseUseCase');

  const DeleteCustomExerciseUseCase({
    required ExerciseRepository exerciseRepository,
    CustomExerciseMediaStore? mediaStore,
  }) : _exerciseRepository = exerciseRepository,
       _mediaStore = mediaStore;

  final ExerciseRepository _exerciseRepository;
  final CustomExerciseMediaStore? _mediaStore;

  Future<void> delete(int exerciseId) async {
    _logger.info('delete — exerciseId: $exerciseId');
    try {
      final media = _mediaStore == null
          ? null
          : (await _exerciseRepository.getCustomExerciseDetail(
              exerciseId,
            ))?.demoMedia?.savedPath;
      await _exerciseRepository.deleteCustomExercise(exerciseId);
      final store = _mediaStore;
      if (media != null && store != null) unawaited(store.deleteDemo(media));
    } catch (e) {
      _logger.error('delete — failure', error: e);
      rethrow;
    }
  }
}
