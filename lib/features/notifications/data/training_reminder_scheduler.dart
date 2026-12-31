import 'dart:async';

import 'package:aedify/core/notifications/local_notifications_host.dart';
import 'package:aedify/features/notifications/domain/training_reminder.dart';
import 'package:aedify/features/notifications/notification_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

abstract interface class TrainingReminderScheduler {
  /// Reminders the user tapped, including the one that opened the app.
  Stream<TrainingReminderType> get taps;

  /// Whether this phone lets the app notify. Asks first when [request].
  Future<bool> permission({bool request = false});

  /// Replaces every scheduled training reminder.
  Future<void> replace(List<PlannedReminder> reminders);

  /// Shows a reminder now.
  Future<void> show(TrainingReminderType type);
}

class LocalTrainingReminderScheduler implements TrainingReminderScheduler {
  LocalTrainingReminderScheduler({LocalNotificationsHost? host})
    : _host = host ?? LocalNotificationsHost.instance;

  /// Outside the check-in (61000+) and rest-timer (62000) ids.
  static const firstId = 63000;
  static const maxScheduled = 40;
  static const _immediateId = firstId + maxScheduled;
  static const channelId = 'aedify_training';
  static const _payloadPrefix = 'training:';

  final LocalNotificationsHost _host;
  late final _taps = StreamController<TrainingReminderType>.broadcast(
    onListen: _listen,
  );
  StreamSubscription<NotificationResponse>? _responses;
  bool _launchRead = false;

  @override
  Stream<TrainingReminderType> get taps => _taps.stream;

  static TrainingReminderType? decode(NotificationResponse? response) {
    final payload = response?.payload;
    if (payload == null || !payload.startsWith(_payloadPrefix)) return null;
    final name = payload.substring(_payloadPrefix.length);
    return TrainingReminderType.values
        .where((type) => type.name == name)
        .firstOrNull;
  }

  void _listen() {
    if (!LocalNotificationsHost.supported) return;
    _responses ??= _host.responses.listen((response) => _tap(decode(response)));
    unawaited(_readLaunch());
  }

  void _tap(TrainingReminderType? type) {
    if (type != null && !_taps.isClosed) _taps.add(type);
  }

  Future<void> _readLaunch() async {
    if (_launchRead) return;
    _launchRead = true;
    try {
      await _host.initialize();
      final launch = await _host.plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _tap(decode(launch?.notificationResponse));
      }
    } catch (_) {
      // Opening the app on its usual screen is the right fallback.
    }
  }

  @override
  Future<bool> permission({bool request = false}) async {
    if (!LocalNotificationsHost.supported) return false;
    await _host.initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _host.plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (request) await android?.requestNotificationsPermission();
      return await android?.areNotificationsEnabled() ?? false;
    }
    final ios = _host.plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (request) await ios?.requestPermissions(alert: true, sound: true);
    final status = await ios?.checkPermissions();
    return status != null &&
        ((status.isEnabled && status.isAlertEnabled) ||
            status.isProvisionalEnabled);
  }

  @override
  Future<void> replace(List<PlannedReminder> reminders) async {
    if (!LocalNotificationsHost.supported) return;
    await _host.initialize();
    final pending = await _host.plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.id >= firstId && request.id < _immediateId) {
        await _host.plugin.cancel(id: request.id);
      }
    }
    for (final (index, reminder) in reminders.take(maxScheduled).indexed) {
      await _host.plugin.zonedSchedule(
        id: firstId + index,
        title: AppStrings.appTitle,
        body: NotificationStrings.body(reminder.type),
        scheduledDate: tz.TZDateTime.from(reminder.at.toUtc(), tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '$_payloadPrefix${reminder.type.name}',
        notificationDetails: _details,
      );
    }
  }

  @override
  Future<void> show(TrainingReminderType type) async {
    if (!LocalNotificationsHost.supported) return;
    await _host.initialize();
    await _host.plugin.show(
      id: _immediateId,
      title: AppStrings.appTitle,
      body: NotificationStrings.body(type),
      payload: '$_payloadPrefix${type.name}',
      notificationDetails: _details,
    );
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      NotificationStrings.channel,
      icon: LocalNotificationsHost.androidIcon,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      visibility: NotificationVisibility.private,
    ),
    iOS: DarwinNotificationDetails(presentBadge: false),
  );

  Future<void> dispose() async {
    await _responses?.cancel();
    await _taps.close();
  }
}
