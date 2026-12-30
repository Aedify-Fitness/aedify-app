import 'dart:async';

import 'package:aedify/core/notifications/local_notifications_host.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/core/storage/preferences_service.dart';
import 'package:aedify/features/workout_execution/data/rest_timer_alerts.dart';
import 'package:aedify/features/workout_execution/domain/rest_alert_strings.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<MethodCall> calls;
  late bool exact;
  late PreferencesService preferences;

  setUp(() {
    LocalNotificationsHost.resetForTest();
    SharedPreferences.setMockInitialValues({});
    preferences = PreferencesService();
    calls = [];
    exact = false;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'initialize' => true,
            'areNotificationsEnabled' => true,
            'canScheduleExactNotifications' => exact,
            'requestExactAlarmsPermission' => false,
            _ => null,
          };
        });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  List<String> methods() => calls.map((c) => c.method).toList();

  test('gives the audio back to other apps once the chime ends', () async {
    const player = MethodChannel('xyz.luan/audioplayers');
    const global = MethodChannel('xyz.luan/audioplayers.global');
    const events = EventChannel('xyz.luan/audioplayers/events/chime');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(player, (call) async => null);
    messenger.setMockMethodCallHandler(global, (call) async => null);
    MockStreamHandlerEventSink? sink;
    messenger.setMockStreamHandler(
      events,
      MockStreamHandler.inline(onListen: (_, events) => sink = events),
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(player, null);
      messenger.setMockMethodCallHandler(global, null);
      messenger.setMockStreamHandler(events, null);
    });

    var released = 0;
    final alerts = LocalRestTimerAlerts(
      preferences: preferences,
      player: () => AudioPlayer(playerId: 'chime'),
      releaseAudio: () async => released++,
    );
    addTearDown(alerts.dispose);
    // Loading the asset never finishes here; only the events matter.
    unawaited(alerts.chime());
    await pumpEventQueue();
    expect(sink, isNotNull);
    expect(released, 0);

    sink!.success({'event': 'audio.onComplete'});
    await pumpEventQueue();
    expect(released, 1);
  });

  test('asks for exact alarms once, ever', () async {
    final alerts = LocalRestTimerAlerts(preferences: preferences);
    await alerts.prepare();
    await alerts.prepare();
    expect(
      methods().where((m) => m == 'requestExactAlarmsPermission'),
      hasLength(1),
    );
    expect(
      await preferences.getBool(PreferenceKey.restAlarmPermissionAsked),
      isTrue,
    );
    // A new app run (new service) does not ask again.
    calls.clear();
    await LocalRestTimerAlerts(preferences: preferences).prepare();
    expect(methods(), isNot(contains('requestExactAlarmsPermission')));
  });

  test('schedules generic copy on the channel for the chosen sound', () async {
    exact = true;
    final alerts = LocalRestTimerAlerts(preferences: preferences);
    final at = DateTime.now().add(const Duration(seconds: 90));
    await alerts.schedule(at, sound: false, vibrate: true);
    final call = calls.singleWhere((c) => c.method == 'zonedSchedule');
    final args = call.arguments as Map;
    expect(args['id'], LocalRestTimerAlerts.notificationId);
    expect(args['title'], RestAlertStrings.title);
    expect(args['body'], RestAlertStrings.body);
    final details = args['platformSpecifics'] as Map;
    expect(
      details['scheduleMode'],
      AndroidScheduleMode.exactAllowWhileIdle.name,
    );
    expect(
      details['channelId'],
      LocalRestTimerAlerts.channelId(sound: false, vibrate: true),
    );
    expect(details['playSound'], isFalse);
    expect(details['enableVibration'], isTrue);

    await alerts.cancel();
    final cancel = calls.lastWhere((c) => c.method == 'cancel');
    final id = cancel.arguments is int
        ? cancel.arguments
        : (cancel.arguments as Map)['id'];
    expect(id, LocalRestTimerAlerts.notificationId);
  });

  test('without exact alarms it falls back to an inexact schedule', () async {
    final alerts = LocalRestTimerAlerts(preferences: preferences);
    await alerts.schedule(
      DateTime.now().add(const Duration(seconds: 60)),
      sound: true,
      vibrate: true,
    );
    final args =
        calls.singleWhere((c) => c.method == 'zonedSchedule').arguments as Map;
    expect(
      (args['platformSpecifics'] as Map)['scheduleMode'],
      AndroidScheduleMode.inexactAllowWhileIdle.name,
    );
  });

  test('a time already past schedules nothing', () async {
    await LocalRestTimerAlerts(preferences: preferences).schedule(
      DateTime.now().subtract(const Duration(seconds: 1)),
      sound: true,
      vibrate: true,
    );
    expect(methods(), isNot(contains('zonedSchedule')));
  });

  test('platform failures never escape', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (call) async => throw PlatformException(code: 'boom'),
        );
    final alerts = LocalRestTimerAlerts(preferences: preferences);
    await alerts.prepare();
    await alerts.schedule(
      DateTime.now().add(const Duration(seconds: 60)),
      sound: true,
      vibrate: true,
    );
    await alerts.cancel();
  });
}
