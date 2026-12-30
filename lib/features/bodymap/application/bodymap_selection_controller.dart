import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/data/bodymap_asset_contract.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BodymapSelectionState {
  const BodymapSelectionState({required this.side, this.selected = const {}});

  final BodymapViewSide side;

  /// Muscles picked so far, on either side of the body.
  final Set<BodymapBucket> selected;

  BodymapSelectionState copyWith({
    BodymapViewSide? side,
    Set<BodymapBucket>? selected,
  }) => BodymapSelectionState(
    side: side ?? this.side,
    selected: selected ?? this.selected,
  );
}

/// The "Browse by muscle" page's choices. It starts from the Library's
/// current body-map filter and resets when the page closes.
class BodymapSelectionController extends Notifier<BodymapSelectionState> {
  @override
  BodymapSelectionState build() {
    final muscles = ref
        .read(AppProviders.exerciseSearchControllerProvider)
        .filters
        .muscles;
    final front = BodymapAssetContract.allBucketsForSide(
      BodymapViewSide.front,
    ).toSet();
    // Open on the back when everything chosen is only on the back.
    final side = muscles.isNotEmpty && !muscles.any(front.contains)
        ? BodymapViewSide.back
        : BodymapViewSide.front;
    return BodymapSelectionState(side: side, selected: muscles);
  }

  void toggle(BodymapBucket bucket) {
    final selected = {...state.selected};
    if (!selected.remove(bucket)) selected.add(bucket);
    state = state.copyWith(selected: selected);
  }

  void clear() => state = state.copyWith(selected: const {});

  void flip() => setSide(
    state.side == BodymapViewSide.front
        ? BodymapViewSide.back
        : BodymapViewSide.front,
  );

  void setSide(BodymapViewSide side) => state = state.copyWith(side: side);
}
