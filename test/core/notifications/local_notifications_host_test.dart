import 'package:aedify/core/notifications/local_notifications_host.dart';
import 'package:aedify/features/progress_media/data/progress_reminder_scheduler.dart';
import 'package:aedify/features/progress_media/domain/progress_reminder.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<MethodCall> calls;

  setUp(() {
    LocalNotificationsHost.resetForTest();
    calls = [];
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'getNotificationAppLaunchDetails' => {
              'notificationLaunchedApp': false,
            },
            _ => false,
          };
        });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'a later feature adds its iOS categories instead of losing them',
    () async {
      final host = LocalNotificationsHost.instance;
      await host.initialize();
      await host.initialize();
      expect(calls.where((c) => c.method == 'initialize'), hasLength(1));

      final reminders = LocalProgressReminderScheduler();
      addTearDown(reminders.dispose);
      await reminders.initialize();
      final inits = calls.where((c) => c.method == 'initialize').toList();
      expect(inits, hasLength(2));
      expect(
        (inits.last.arguments as Map)['notificationCategories'],
        hasLength(1),
      );

      await host.initialize();
      expect(calls.where((c) => c.method == 'initialize'), hasLength(2));
    },
  );

  test('check-in responses still reach the reminder scheduler', () async {
    final reminders = LocalProgressReminderScheduler();
    addTearDown(reminders.dispose);
    await reminders.initialize();
    final events = <ProgressReminderEvent>[];
    final subscription = reminders.events.listen(events.add);
    addTearDown(subscription.cancel);
    final generation = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
    final due = DateTime.utc(2026, 12, 15).millisecondsSinceEpoch;
    // A rest-timer tap and a check-in tap arrive through the same plugin.
    for (final arguments in [
      {'notificationId': 62000, 'payload': null},
      {
        'notificationId': LocalProgressReminderScheduler.firstId,
        'payload': 'checkin:$generation:$due',
        'actionId': 'snooze',
      },
    ]) {
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            channel.name,
            channel.codec.encodeMethodCall(
              MethodCall('didReceiveNotificationResponse', {
                ...arguments,
                'notificationResponseType': 1,
              }),
            ),
            (_) {},
          );
    }
    await Future<void>.delayed(Duration.zero);
    expect(events, hasLength(1));
    expect(events.single.action, ProgressReminderAction.snooze);
  });
}
