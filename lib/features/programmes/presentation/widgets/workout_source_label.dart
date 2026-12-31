import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/workout_source.dart';

/// Where a saved workout or programme came from, as the library shows it.
abstract final class WorkoutSourceLabel {
  static bool isAiGenerated(String? source) =>
      WorkoutSource.fromDb(source) == WorkoutSource.aiGenerated;

  static bool isCustom(String? source) =>
      switch (WorkoutSource.fromDb(source)) {
        WorkoutSource.aiGenerated || WorkoutSource.aiChat => false,
        _ => true,
      };

  static String of(String? source) => switch (WorkoutSource.fromDb(source)) {
    WorkoutSource.aiGenerated => AppStrings.aiGenerated,
    WorkoutSource.aiChat => AppStrings.aiChat,
    _ => AppStrings.custom,
  };
}
