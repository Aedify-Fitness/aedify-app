import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path/path.dart' as p;
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/core/tts/exercise_tts_service.dart';

class FlutterExerciseTtsService implements ExerciseTtsService {
  static final _logger = AppLogger(name: 'FlutterExerciseTtsService');

  FlutterExerciseTtsService({
    required FlutterTts flutterTts,
    required LocalFileStore fileStore,
    TargetPlatform? platform,
  }) : _flutterTts = flutterTts,
       _fileStore = fileStore,
       _platform = platform ?? defaultTargetPlatform;

  final FlutterTts _flutterTts;
  final LocalFileStore _fileStore;
  final TargetPlatform _platform;

  @override
  Future<bool> isAvailable() async {
    try {
      // iOS uses the system speech synthesizer and has no engine-list API.
      if (_platform == TargetPlatform.iOS) return true;
      if (_platform != TargetPlatform.android) return false;
      final engines = await _flutterTts.getEngines;
      final available = engines is List && engines.isNotEmpty;
      _logger.info('isAvailable — result: $available');
      return available;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> speak(String text) async {
    _flutterTts.setCompletionHandler(() {});
    // Completes when speech ends (or is stopped) so callers can reset state.
    await _flutterTts.awaitSpeakCompletion(true);
    await _flutterTts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _flutterTts.stop();
  }

  @override
  Future<String?> synthesizeToFile({
    required String text,
    required String relativeOutputPath,
  }) async {
    _logger.info('synthesizeToFile — start');
    try {
      final absolutePath = await _fileStore.toAbsolutePath(relativeOutputPath);
      final dir = Directory(p.dirname(absolutePath));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      await _flutterTts.awaitSynthCompletion(true);
      final result = await _flutterTts.synthesizeToFile(
        text,
        absolutePath,
        true,
      );

      if (result == 1 && await File(absolutePath).exists()) {
        _logger.info('synthesizeToFile — complete');
        return relativeOutputPath;
      }

      return null;
    } catch (e) {
      _logger.error('synthesizeToFile failed', error: e);
      return null;
    }
  }
}
