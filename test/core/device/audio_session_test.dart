import 'package:aedify/core/device/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<String> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AudioSession.channel, (call) async {
          calls.add(call.method);
          return null;
        });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AudioSession.channel, null);
  });

  test('asks iOS to release the audio session', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await AudioSession.releaseToOthers();
    expect(calls, ['release']);
  });

  test('does nothing on Android, which gives focus back itself', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await AudioSession.releaseToOthers();
    expect(calls, isEmpty);
  });

  test('a native failure is logged, not thrown', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AudioSession.channel, (call) async {
          throw PlatformException(code: 'unavailable');
        });
    await expectLater(AudioSession.releaseToOthers(), completes);
  });
}
