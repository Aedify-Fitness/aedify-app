import 'package:aedify/ai/reference/reference_file.dart';

/// Copy for Settings → Reference files and Settings → Data.
abstract final class DataSettingsStrings {
  static const referenceFiles = 'Reference files';
  static const referenceFilesIntro =
      'Fitness guides that come with the app. AI requests use up to three that '
      'fit the request. Switch off any you don’t want sent to your AI provider.';
  static const referenceFilesUnavailable =
      'Couldn’t save that choice. Try again.';
  static String referenceFilesOn(int on, int total) => '$on of $total on';

  static String title(ReferenceFile file) => switch (file) {
    ReferenceFile.overview => 'Overview',
    ReferenceFile.gettingStarted => 'Getting started',
    ReferenceFile.weightLoss => 'Weight loss',
    ReferenceFile.muscleBuilding => 'Muscle building',
    ReferenceFile.nutrition => 'Nutrition and diet',
    ReferenceFile.programming => 'Exercise programming',
    ReferenceFile.faq => 'Common questions',
    ReferenceFile.supplements => 'Supplements',
    ReferenceFile.glossary => 'Glossary',
    ReferenceFile.powerbuilding => 'Powerbuilding',
  };

  static String description(ReferenceFile file) => switch (file) {
    ReferenceFile.overview => 'Used when no other guide fits',
    ReferenceFile.gettingStarted => 'First weeks in the gym, form, warm-ups',
    ReferenceFile.weightLoss => 'Calorie deficit, cardio, keeping muscle',
    ReferenceFile.muscleBuilding => 'Volume, effort and eating to grow',
    ReferenceFile.nutrition => 'Calories, protein, carbs and meals',
    ReferenceFile.programming => 'Splits, progression and deloads',
    ReferenceFile.faq => 'Soreness, rest, missed workouts',
    ReferenceFile.supplements => 'What helps, what doesn’t',
    ReferenceFile.glossary => 'Training terms explained',
    ReferenceFile.powerbuilding => 'Strength and size, not for beginners',
  };

  static const exportData = 'Export all data';
  static const exportDataHint = 'Saves a JSON file where you choose';
  static const exporting = 'Preparing your file…';
  static const exportTitle = 'Export all your data?';
  static const exportMessage =
      'The file has your profile, measurements, programs, workouts, logs and '
      'progress check-in details. It doesn’t include photos, videos, API keys '
      'or AI requests. Anyone who opens the file can read it.';
  static const exportAction = 'Export';
  static const exportSaved = 'Data exported';
  static const exportFailed = 'Couldn’t export your data. Try again.';
  static const exportTooLarge = 'Your data is too large to export as one file.';

  static const deleteData = 'Delete all data';
  static const deleteDataHint = 'Removes everything you added to the app';
  static const deleting = 'Deleting…';
  static const deleteTitle = 'Delete all your data?';
  static const deleteMessage =
      'This deletes your profile, programs, workouts, logs, measurements, '
      'progress photos and videos, custom exercises, settings and API keys. '
      'The downloaded exercise library stays.';
  static const deleteContinue = 'Continue';
  static const deleteFinalTitle = 'This can’t be undone';
  static const deleteFinalMessage =
      'There is no backup. Export your data first if you want to keep a copy. '
      'The app will start again from the beginning.';
  static const deleteFinalAction = 'Delete everything';
  static const startOver = 'Start over';
  static const startOverTitle = 'Delete everything and start over?';
  static const startOverMessage =
      'This permanently deletes the locked data, along with your photos, '
      'videos, AI keys and settings on this phone. It can’t be undone.';
  static const deleteFailed =
      'Some data couldn’t be deleted. Try again to finish.';
}
