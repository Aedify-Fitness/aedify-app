import 'package:aedify/shared/constants/app_strings.dart';

/// Copy for live Home summaries; detailed evidence remains in Stats.
abstract final class HomeStrings {
  static const plateauChecks = 'Plateau checks';
  static const noPlateauAlerts =
      'No active plateau alerts. View your training in Stats.';
  static const noVolumeThisWeek = 'No weighted working sets this week.';
  static const viewStats = 'View Stats';
  static String plateauCount(int count) =>
      '$count ${count == 1 ? 'exercise needs' : 'exercises need'} a training review.';

  static const dayStreak = 'Day streak';
  static String streakSemantics(int trained, int rest) =>
      'Last 7 days, $trained trained, $rest rest';
  static String volumeChange(String arrow, String percent) =>
      '$arrow $percent% vs last week';
  static const volumeUp = '↑';
  static const volumeDown = '↓';
  static const openPlateauDetails = 'Open plateau details';
  static const details = 'Details';
  static String sessionsLeft(int count) =>
      '$count ${count == 1 ? 'session' : 'sessions'} left';
  static const soon = 'Soon';
  static String workoutMeta(int exercises, int minutes) =>
      '$exercises ${exercises == 1 ? 'exercise' : 'exercises'} · $minutes ${AppStrings.durationUnit}';
  static const dayDone = 'done';
  static const dayToday = 'today';
  static const dayPlanned = 'planned';
  static const dayRest = 'rest';
  static String daySemantics(String date, String state) => '$date, $state';

  // First run.
  static const programFinished = 'Program finished';
  static String finishedTitle(String name) => 'You finished $name';
  static const finishedMessage = 'Nice work. What would you like to do next?';
  static const repeatProgram = 'Repeat from next week';
  static const chooseAnother = 'Choose another';
  static const notNow = 'Not now';
  static String startsOn(String date) => 'Your program starts $date.';
  static const welcome = 'Welcome to Aedify';
  static const firstSessionTitle = "Let's log your first session";
  static const startHere = 'Start here';
  static const pickHowToTrain = 'Pick how you want to train';
  static const buildProgram = 'Build a program';
  static const justLogWorkout = 'Just log a workout';
  static const firstWeek = 'Your first week';
  static const setUpProfile = 'Set up your profile';
  static const chooseProgram = 'Build or choose a program';
  static const logFirstWorkout = 'Log your first workout';
  static const baselineCheckIn = 'Take a baseline check-in';
  static const streakStartsWith = 'Starts with workout 1';
  static const records = 'Records';
  static const recordsHint = 'Your first sets set them';
  static const completed = 'completed';
  static const notCompleted = 'not completed';
}
