import 'dart:io';

import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/core/tts/flutter_exercise_tts_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late LocalFileStore files;
  late _FakeFlutterTts tts;

  setUp(() {
    root = Directory.systemTemp.createTempSync('aedify_tts_');
    files = LocalFileStore(basePath: root.path);
    tts = _FakeFlutterTts();
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('iOS availability does not call the Android engine API', () async {
    final service = FlutterExerciseTtsService(
      flutterTts: tts,
      fileStore: files,
      platform: TargetPlatform.iOS,
    );

    expect(await service.isAvailable(), isTrue);
    expect(tts.engineChecks, 0);
  });

  test('Android availability requires an installed engine', () async {
    final service = FlutterExerciseTtsService(
      flutterTts: tts,
      fileStore: files,
      platform: TargetPlatform.android,
    );

    expect(await service.isAvailable(), isFalse);
    tts.engines = ['installed-engine'];
    expect(await service.isAvailable(), isTrue);
    expect(tts.engineChecks, 2);
  });

  test('synthesis writes to the managed path and returns it', () async {
    final service = FlutterExerciseTtsService(
      flutterTts: tts,
      fileStore: files,
      platform: TargetPlatform.iOS,
    );
    const relativePath = 'audio-cache/exercise_steps/1/0-test.wav';

    expect(
      await service.synthesizeToFile(
        text: 'Step one',
        relativeOutputPath: relativePath,
      ),
      relativePath,
    );
    expect(tts.awaitCompletion, isTrue);
    expect(tts.fullPath, isTrue);
    expect(tts.outputPath, await files.toAbsolutePath(relativePath));
    expect(await File(tts.outputPath!).exists(), isTrue);
  });

  test('synthesis returns null when the plugin writes no file', () async {
    tts.writeOutput = false;
    final service = FlutterExerciseTtsService(
      flutterTts: tts,
      fileStore: files,
      platform: TargetPlatform.iOS,
    );

    expect(
      await service.synthesizeToFile(
        text: 'Step one',
        relativeOutputPath: 'audio-cache/exercise_steps/1/0-test.wav',
      ),
      isNull,
    );
  });
}

class _FakeFlutterTts extends FlutterTts {
  List<String> engines = [];
  int engineChecks = 0;
  bool awaitCompletion = false;
  bool fullPath = false;
  bool writeOutput = true;
  String? outputPath;

  @override
  Future<dynamic> get getEngines async {
    engineChecks++;
    return engines;
  }

  @override
  Future<dynamic> awaitSynthCompletion(bool value) async {
    awaitCompletion = value;
    return 1;
  }

  @override
  Future<dynamic> synthesizeToFile(
    String text,
    String fileName, [
    bool isFullPath = false,
  ]) async {
    outputPath = fileName;
    fullPath = isFullPath;
    if (writeOutput) await File(fileName).writeAsBytes([1, 2, 3]);
    return 1;
  }
}
