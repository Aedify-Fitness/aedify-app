import 'package:aedify/features/notifications/domain/training_reminder.dart';

/// Copy for training reminders. Notification text is fixed: it can show on a
/// locked screen, so it never names an exercise, a program or a number.
abstract final class NotificationStrings {
  static const title = 'Training reminders';
  static const intro =
      'Choose what you want to hear about. Reminders are made on this phone '
      'and never show workout details.';
  static const allOff = 'Off';
  static String on(int count) => '$count on';

  static const permissionDenied =
      'Notifications are blocked for Aedify. Allow them in your phone’s '
      'settings to get reminders.';
  static const appDisabled =
      'Notifications are off in Aedify’s settings. Turn them on to get '
      'reminders.';
  static const failed = 'Couldn’t set your reminders. Try again.';

  static const time = 'Workout reminder time';
  static const channel = 'Training reminders';

  static String label(TrainingReminderType type) => switch (type) {
    TrainingReminderType.workout => 'Workout days',
    TrainingReminderType.streak => 'Keep your streak',
    TrainingReminderType.deload => 'Deload weeks',
    TrainingReminderType.plateau => 'Stalled lifts',
  };

  static String hint(TrainingReminderType type) => switch (type) {
    TrainingReminderType.workout => 'On days your program has a workout',
    TrainingReminderType.streak =>
      'In the evening, when a missed day would end it',
    TrainingReminderType.deload => 'The evening before a lighter week',
    TrainingReminderType.plateau => 'When a lift stops progressing',
  };

  static String body(TrainingReminderType type) => switch (type) {
    TrainingReminderType.workout => 'You have a workout planned today.',
    TrainingReminderType.streak => 'Train today to keep your streak going.',
    TrainingReminderType.deload =>
      'Your deload week is about to start. Take it lighter.',
    TrainingReminderType.plateau =>
      'One of your lifts has stalled. Open Stats to see it.',
  };
}
