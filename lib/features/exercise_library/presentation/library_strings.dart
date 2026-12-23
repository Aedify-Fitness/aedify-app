import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';

/// Copy for the v2 Library tab.
abstract final class LibraryStrings {
  static const worksOffline = 'works offline';
  static const tapTheBodyMap = 'Tap the body map';
  static const savedWorkouts = 'Saved workouts';
  static const allExercises = 'All exercises';
  static const favourite = 'Favourite';
  static const notFavourite = 'Not a favourite';
  static const addFavourite = 'Add to favourites';
  static const removeFavourite = 'Remove from favourites';
  static const custom = 'Custom';

  static const worksOfflineSentence = 'Works offline';
  static String subtitle(String count) => '$count exercises · $worksOffline';
  static String templates(int count) =>
      '$count ${count == 1 ? 'template' : 'templates'}';
  static String results(int count) =>
      '$count ${count == 1 ? 'result' : 'results'}';

  /// Body-map muscles as one label ("Chest, Back"), or null when none.
  static String? muscles(Set<BodymapBucket> muscles) => muscles.isEmpty
      ? null
      : [
          for (final bucket in BodymapBucket.values)
            if (muscles.contains(bucket)) bucket.label,
        ].join(', ');
  static String removeMuscles(String label) => 'Remove $label';
  static String meta(Iterable<String> parts) =>
      parts.where((part) => part.isNotEmpty).join(' · ');
}
