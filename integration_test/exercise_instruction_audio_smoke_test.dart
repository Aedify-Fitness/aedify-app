import 'dart:io';

import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/core/tts/flutter_exercise_tts_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'iOS exercise instructions speak and synthesize locally',
    (tester) async {
      final root = await (await getTemporaryDirectory()).createTemp(
        'aedify_exercise_audio_',
      );
      final service = FlutterExerciseTtsService(
        flutterTts: FlutterTts(),
        fileStore: LocalFileStore(basePath: root.path),
      );
      try {
        expect(await service.isAvailable(), isTrue);
        await service.speak('Step one. Press the weight.');
        const relativePath = 'audio-cache/exercise_steps/1/0-test.wav';
        expect(
          await service.synthesizeToFile(
            text: 'Press the weight.',
            relativeOutputPath: relativePath,
          ),
          relativePath,
        );
      } finally {
        await service.stop();
        await root.delete(recursive: true);
      }
    },
    skip: !Platform.isIOS,
  );
}
