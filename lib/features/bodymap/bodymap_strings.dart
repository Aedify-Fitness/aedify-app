import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/shared/constants/app_strings.dart';

/// Copy for the "Browse by muscle" page.
abstract final class BodymapStrings {
  static const title = AppStrings.browseByMuscle;
  static const flip = 'Flip';
  static const flipTooltip = 'Show the other side';
  static const selectedLegend = 'Selected';
  static const alsoWorked = 'Also worked';
  static const tapToAdd = 'Tap to add';
  static const clear = 'Clear';
  static const noneSelected = 'Tap a muscle or pick one below';
  static const counting = 'Counting…';

  static String side(BodymapViewSide side) => switch (side) {
    BodymapViewSide.front => AppStrings.bodymapFront,
    BodymapViewSide.back => AppStrings.bodymapBack,
  };

  static String selected(Iterable<String> labels) =>
      'Selected: ${labels.join(', ')}';

  /// "Front body map. Selected: Chest".
  static String figure(BodymapViewSide side, Iterable<String> labels) =>
      '${BodymapStrings.side(side)} body map. '
      '${labels.isEmpty ? 'Nothing selected' : selected(labels)}';
}
