import 'dart:async';

import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/features/exercise_library/data/custom_exercise_media_store.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_draft.dart';

/// Saves a custom exercise and its on-device demo media.
///
/// A newly picked photo or video is copied into app storage before the row is
/// written and removed again if the write fails. A replaced or removed file is
/// deleted only after the row no longer refers to it.
class SaveCustomExerciseUseCase {
  static final _logger = AppLogger(name: 'SaveCustomExerciseUseCase');

  const SaveCustomExerciseUseCase({
    required ExerciseRepository exerciseRepository,
    CustomExerciseMediaStore? mediaStore,
  }) : _exerciseRepository = exerciseRepository,
       _mediaStore = mediaStore;

  final ExerciseRepository _exerciseRepository;
  final CustomExerciseMediaStore? _mediaStore;

  Future<int> create(CustomExerciseDraft draft) async {
    _logger.info('save (create)');
    final imported = await _importPending(draft);
    try {
      final id = await _exerciseRepository.createCustomExercise(
        draft.toSeed(demoMediaPath: imported),
      );
      _cleanUp();
      return id;
    } catch (e) {
      _logger.error('save — failure', error: e);
      if (imported != null) await _mediaStore?.deleteDemo(imported);
      rethrow;
    }
  }

  Future<void> update({
    required int exerciseId,
    required CustomExerciseDraft draft,
  }) async {
    _logger.info('save (update)');
    final previous = (await _exerciseRepository.getCustomExerciseDetail(
      exerciseId,
    ))?.demoMedia?.savedPath;
    final imported = await _importPending(draft);
    try {
      await _exerciseRepository.updateCustomExercise(
        exerciseId: exerciseId,
        seed: draft.toSeed(demoMediaPath: imported),
      );
    } catch (e) {
      _logger.error('save — failure (update)', error: e);
      if (imported != null) await _mediaStore?.deleteDemo(imported);
      rethrow;
    }
    final current = imported ?? draft.demoMedia?.savedPath;
    _cleanUp(replaced: previous != current ? previous : null);
  }

  /// Housekeeping after a successful save; it never fails the save and the
  /// caller does not wait for it.
  void _cleanUp({String? replaced}) {
    final store = _mediaStore;
    if (store == null) return;
    unawaited(() async {
      if (replaced != null) await store.deleteDemo(replaced);
      await store.removeUnreferenced();
    }());
  }

  Future<String?> _importPending(CustomExerciseDraft draft) async {
    final media = draft.demoMedia;
    final source = media?.pendingSourcePath;
    if (media == null || source == null) return null;
    final store = _mediaStore;
    if (store == null) {
      throw StateError('Demo media needs a media store');
    }
    return store.importDemo(sourcePath: source, type: media.type);
  }
}
