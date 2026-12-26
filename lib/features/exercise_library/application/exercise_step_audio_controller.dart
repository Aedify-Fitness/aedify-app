import 'dart:convert';
import 'dart:io';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/features/exercise_library/domain/exercise_step_audio_state.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

class ExerciseStepAudioController
    extends Notifier<Map<String, ExerciseStepAudioState>> {
  static final _logger = AppLogger(name: 'ExerciseStepAudioController');

  @override
  Map<String, ExerciseStepAudioState> build() => {};

  String _key(int exerciseId, int stepIndex) => '$exerciseId:$stepIndex';

  String _computeTextHash(String text) {
    final bytes = utf8.encode(text);
    return sha256.convert(bytes).toString();
  }

  String _cacheId(int exerciseId, int stepIndex, String textHash) =>
      '$exerciseId:$stepIndex:$textHash';

  Future<void> playStep({
    required int exerciseId,
    required int stepIndex,
    required String text,
  }) async {
    _logger.info('playStep — exerciseId: $exerciseId, stepIndex: $stepIndex');
    final key = _key(exerciseId, stepIndex);

    state = {
      ...state,
      key: const ExerciseStepAudioState(
        phase: ExerciseStepAudioPhase.checkingCache,
      ),
    };

    try {
      final ttsService = ref.read(AppProviders.exerciseTtsServiceProvider);
      final dao = ref.read(AppProviders.exerciseAudioCacheDaoProvider);
      final fileStore = ref.read(AppProviders.localFileStoreProvider);

      final available = await ttsService.isAvailable();
      _logger.info('playStep — TTS available: $available');
      if (!available) {
        state = {
          ...state,
          key: const ExerciseStepAudioState(
            phase: ExerciseStepAudioPhase.unavailable,
            errorCode: AppErrorCodes.ttsUnavailable,
            errorMessage: AppErrorStrings.ttsUnavailableMessage,
          ),
        };
        return;
      }

      final textHash = _computeTextHash(text);
      final cacheEntry = await dao.getByExerciseAndStep(
        exerciseId: exerciseId,
        stepIndex: stepIndex,
        textHash: textHash,
      );

      if (cacheEntry != null) {
        await dao.updateLastAccessed(
          id: cacheEntry.id,
          lastAccessedAt: DateTime.now(),
        );
      } else {
        state = {
          ...state,
          key: const ExerciseStepAudioState(
            phase: ExerciseStepAudioPhase.generating,
          ),
        };

        final cacheDir = await fileStore.exerciseAudioCacheDir(
          exerciseId.toString(),
        );
        final relativeDir = await fileStore.toRelativePath(cacheDir.path);
        final fileName = '$stepIndex-$textHash.wav';
        final relativePath = p.join(relativeDir, fileName);

        _logger.info('playStep — synthesizing TTS audio');
        final synthesizedPath = await ttsService.synthesizeToFile(
          text: text,
          relativeOutputPath: relativePath,
        );

        if (synthesizedPath != null) {
          final absolutePath = await fileStore.toAbsolutePath(synthesizedPath);
          final file = File(absolutePath);

          int? fileSize;
          try {
            fileSize = await file.length();
          } catch (_) {}

          await dao.upsertCacheEntry(
            ExerciseAudioCacheCompanion.insert(
              id: _cacheId(exerciseId, stepIndex, textHash),
              exerciseId: exerciseId,
              stepIndex: stepIndex,
              textHash: textHash,
              localRelativePath: synthesizedPath,
              fileSizeBytes: fileSize != null
                  ? Value(fileSize)
                  : const Value.absent(),
              generatedAt: DateTime.now(),
            ),
          );
        }
      }

      state = {
        ...state,
        key: ExerciseStepAudioState(
          phase: ExerciseStepAudioPhase.speaking,
          activeStepIndex: stepIndex,
        ),
      };

      await ttsService.speak(text);
      if (!ref.mounted) return;
      if (state[key]?.phase == ExerciseStepAudioPhase.speaking) {
        state = {...state, key: const ExerciseStepAudioState.idle()};
      }
    } catch (e) {
      _logger.error('playStep — failed', error: e);
      state = {
        ...state,
        key: const ExerciseStepAudioState(
          phase: ExerciseStepAudioPhase.failed,
          errorCode: AppErrorCodes.audioPlaybackFailed,
          errorMessage: AppErrorStrings.audioPlaybackFailedMessage,
        ),
      };
    }
  }

  /// State key for reading every step of [exerciseId] in one go.
  static String allStepsKey(int exerciseId) => '$exerciseId:all';

  /// Reads all [steps] aloud as one utterance, numbered, then returns to idle.
  Future<void> playAll({
    required int exerciseId,
    required List<String> steps,
    required String Function(int number, String text) describeStep,
  }) async {
    final key = allStepsKey(exerciseId);
    if (steps.isEmpty) return;
    try {
      final ttsService = ref.read(AppProviders.exerciseTtsServiceProvider);
      if (!await ttsService.isAvailable()) {
        state = {
          ...state,
          key: const ExerciseStepAudioState(
            phase: ExerciseStepAudioPhase.unavailable,
            errorCode: AppErrorCodes.ttsUnavailable,
            errorMessage: AppErrorStrings.ttsUnavailableMessage,
          ),
        };
        return;
      }
      state = {
        ...state,
        key: const ExerciseStepAudioState(
          phase: ExerciseStepAudioPhase.speaking,
        ),
      };
      final text = [
        for (final (index, step) in steps.indexed)
          describeStep(index + 1, step),
      ].join(' ');
      await ttsService.speak(text);
      if (!ref.mounted) return;
      if (state[key]?.phase == ExerciseStepAudioPhase.speaking) {
        state = {...state, key: const ExerciseStepAudioState.idle()};
      }
    } catch (e) {
      _logger.error('playAll — failed', error: e);
      if (!ref.mounted) return;
      state = {
        ...state,
        key: const ExerciseStepAudioState(
          phase: ExerciseStepAudioPhase.failed,
          errorCode: AppErrorCodes.audioPlaybackFailed,
          errorMessage: AppErrorStrings.audioPlaybackFailedMessage,
        ),
      };
    }
  }

  /// Stops reading all steps of [exerciseId].
  Future<void> stopAll(int exerciseId) async {
    final ttsService = ref.read(AppProviders.exerciseTtsServiceProvider);
    await ttsService.stop();
    state = {
      ...state,
      allStepsKey(exerciseId): const ExerciseStepAudioState.idle(),
    };
  }

  Future<void> stop(int exerciseId, int stepIndex) async {
    final key = _key(exerciseId, stepIndex);
    final ttsService = ref.read(AppProviders.exerciseTtsServiceProvider);
    await ttsService.stop();
    state = {...state, key: const ExerciseStepAudioState.idle()};
  }
}
