import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Owns the one local-notifications plugin setup for the app.
///
/// The plugin keeps a single response handler and a single set of iOS
/// categories, so every feature that schedules notifications goes through
/// here. Each caller passes its own iOS categories; the host initializes again
/// only when a new category appears, always with the union and the same
/// handler. Responses are broadcast, and each feature filters its own ids.
class LocalNotificationsHost {
  LocalNotificationsHost({FlutterLocalNotificationsPlugin? plugin})
    : plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static LocalNotificationsHost _instance = LocalNotificationsHost();

  /// The app-wide host.
  static LocalNotificationsHost get instance => _instance;

  /// Starts tests from a fresh, uninitialized host.
  @visibleForTesting
  static void resetForTest() => _instance = LocalNotificationsHost();

  static const androidIcon = 'ic_notification_aedify';

  final FlutterLocalNotificationsPlugin plugin;
  final _responses = StreamController<NotificationResponse>.broadcast();
  final Map<String, DarwinNotificationCategory> _categories = {};
  Future<bool?>? _initializing;

  /// Notification taps and actions, for every feature.
  Stream<NotificationResponse> get responses => _responses.stream;

  /// Whether this platform shows local notifications at all.
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Initializes the plugin without asking for any permission. Returns the
  /// platform's result; a failed attempt can be retried.
  Future<bool?> initialize({
    List<DarwinNotificationCategory> categories = const [],
  }) {
    final added = categories.where(
      (category) => !_categories.containsKey(category.identifier),
    );
    if (added.isNotEmpty) {
      for (final category in added.toList()) {
        _categories[category.identifier] = category;
      }
      _initializing = null;
    }
    return _initializing ??= _initialize().catchError((Object error) {
      _initializing = null;
      throw error;
    });
  }

  Future<bool?> _initialize() => plugin.initialize(
    settings: InitializationSettings(
      android: const AndroidInitializationSettings(androidIcon),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: _categories.values.toList(),
      ),
    ),
    onDidReceiveNotificationResponse: (response) {
      if (!_responses.isClosed) _responses.add(response);
    },
  );
}
