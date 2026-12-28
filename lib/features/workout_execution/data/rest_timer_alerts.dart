import 'dart:async';

import 'package:aedify/core/device/audio_session.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/core/notifications/local_notifications_host.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/core/storage/preferences_service.dart';
import 'package:aedify/features/workout_execution/domain/rest_alert_strings.dart';
import 'package:aedify/shared/constants/sound_assets.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Tells the person rest is over: a chime while the app is open, a local
/// notification while it is in the background. Failures are logged and
/// swallowed; a missing alert must never break the workout.
abstract interface class RestTimerAlerts {
  /// Asks, once, for what the background alert needs: notification
  /// permission and, on Android, exact alarms.
  Future<void> prepare();

  /// Plays the rest-end chime now.
  Future<void> chime();

  /// Schedules the rest-end notification, replacing any earlier one.
  Future<void> schedule(
    DateTime at, {
    required bool sound,
    required bool vibrate,
  });

  /// Removes the scheduled or shown rest-end notification.
  Future<void> cancel();
}

class LocalRestTimerAlerts implements RestTimerAlerts {
  LocalRestTimerAlerts({
    required PreferencesService preferences,
    LocalNotificationsHost? host,
    AudioPlayer Function()? player,
    Future<void> Function()? releaseAudio,
  }) : _preferences = preferences,
       _host = host ?? LocalNotificationsHost.instance,
       _newPlayer = player ?? AudioPlayer.new,
       _releaseAudio = releaseAudio ?? AudioSession.releaseToOthers;

  /// Outside the check-in reminder ids (61000+).
  static const notificationId = 62000;

  static final _logger = AppLogger(name: 'RestTimerAlerts');

  final PreferencesService _preferences;
  final LocalNotificationsHost _host;
  final AudioPlayer Function() _newPlayer;
  final Future<void> Function() _releaseAudio;
  AudioPlayer? _player;
  StreamSubscription<void>? _completions;
  Future<void>? _preparing;

  /// One channel per sound/vibration pair, because Android fixes a channel's
  /// sound and vibration when it is first created.
  static String channelId({required bool sound, required bool vibrate}) =>
      'aedify_rest_end_${sound ? 'sound' : 'quiet'}_'
      '${vibrate ? 'vibrate' : 'still'}';

  bool get _android => defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin => _host.plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> prepare() => _preparing ??= _prepare();

  Future<void> _prepare() async {
    if (!LocalNotificationsHost.supported) return;
    try {
      await _host.initialize();
      if (_android) {
        final android = _androidPlugin;
        if (android == null) return;
        if (await android.areNotificationsEnabled() != true) {
          await android.requestNotificationsPermission();
        }
        final asked =
            await _preferences.getBool(
              PreferenceKey.restAlarmPermissionAsked,
            ) ??
            false;
        if (!asked && await android.canScheduleExactNotifications() == false) {
          await _preferences.setBool(
            PreferenceKey.restAlarmPermissionAsked,
            true,
          );
          await android.requestExactAlarmsPermission();
        }
        return;
      }
      await _host.plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true);
    } catch (error, stackTrace) {
      _logger.warn(
        'rest_alert_prepare_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> chime() async {
    try {
      final player = _player ??= await _createPlayer();
      await player.stop();
      await player.play(AssetSource(SoundAssets.restEnd));
    } catch (error, stackTrace) {
      _logger.warn('rest_chime_failed', error: error, stackTrace: stackTrace);
    }
  }

  Future<AudioPlayer> _createPlayer() async {
    final player = _newPlayer();
    // Once the chime ends, give the audio back so lowered music comes back
    // up (see AudioSession).
    _completions = player.onPlayerComplete.listen(
      (_) => unawaited(_releaseAudio()),
    );
    await player.setReleaseMode(ReleaseMode.stop);
    // Plays even with the iPhone's silent switch on, briefly lowering any
    // music, as the person asked.
    await player.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.duckOthers},
        ),
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          audioFocus: AndroidAudioFocus.gainTransientMayDuck,
        ),
      ),
    );
    return player;
  }

  @override
  Future<void> schedule(
    DateTime at, {
    required bool sound,
    required bool vibrate,
  }) async {
    if (!LocalNotificationsHost.supported) return;
    if (!at.isAfter(DateTime.now())) return;
    try {
      await _host.initialize();
      final exact =
          !_android ||
          await _androidPlugin?.canScheduleExactNotifications() == true;
      await _host.plugin.zonedSchedule(
        id: notificationId,
        title: RestAlertStrings.title,
        body: RestAlertStrings.body,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId(sound: sound, vibrate: vibrate),
            RestAlertStrings.channelName(sound: sound, vibrate: vibrate),
            channelDescription: RestAlertStrings.channelDescription,
            icon: LocalNotificationsHost.androidIcon,
            importance: Importance.high,
            priority: Priority.high,
            playSound: sound,
            enableVibration: vibrate,
            category: AndroidNotificationCategory.reminder,
            visibility: NotificationVisibility.public,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: sound,
            presentBadge: false,
          ),
        ),
      );
    } catch (error, stackTrace) {
      _logger.warn(
        'rest_alert_schedule_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> cancel() async {
    if (!LocalNotificationsHost.supported) return;
    try {
      await _host.plugin.cancel(id: notificationId);
    } catch (error, stackTrace) {
      _logger.warn(
        'rest_alert_cancel_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void dispose() {
    unawaited(_completions?.cancel());
    unawaited(_disposePlayer());
  }

  Future<void> _disposePlayer() async {
    try {
      await _player?.dispose();
    } catch (error, stackTrace) {
      _logger.warn(
        'rest_chime_dispose_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
