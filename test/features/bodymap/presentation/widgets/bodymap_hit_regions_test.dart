import 'dart:io';
import 'dart:ui';

import 'package:aedify/features/bodymap/data/bodymap_asset_contract.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_hit_regions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BodymapHitRegions regions(BodymapViewSide side) => BodymapHitRegions.parse(
    File(BodymapAssetContract.assetPathForSide(side)).readAsStringSync(),
    BodymapAssetContract.mappingForSide(side),
  );

  test('reads the drawing size from the viewBox', () {
    expect(
      regions(BodymapViewSide.front).viewBox,
      const Rect.fromLTWH(0, 0, 300, 600),
    );
  });

  test('finds muscles at drawing coordinates', () {
    final front = regions(BodymapViewSide.front);
    const size = Size(300, 600);
    expect(front.hit(const Offset(118, 110), size), BodymapBucket.chest);
    expect(front.hit(const Offset(5, 5), size), isNull);

    final back = regions(BodymapViewSide.back);
    expect(back.hit(const Offset(145, 150), size), BodymapBucket.back);
    expect(back.hit(const Offset(40, 80), size), BodymapBucket.back);
  });

  test('scales and centres taps for a box of another shape', () {
    final front = regions(BodymapViewSide.front);
    // 190 × 360 box: the drawing is scaled by 0.6 and centred across.
    const size = Size(190, 360);
    const chest = Offset(5 + 118 * 0.6, 110 * 0.6);
    expect(front.hit(chest, size), BodymapBucket.chest);
  });

  test('every mapped muscle can be hit somewhere', () {
    for (final side in BodymapViewSide.values) {
      final map = regions(side);
      final found = <BodymapBucket>{};
      for (var y = 0.0; y < 600; y += 3) {
        for (var x = 0.0; x < 300; x += 3) {
          final bucket = map.hit(Offset(x, y), const Size(300, 600));
          if (bucket != null) found.add(bucket);
        }
      }
      expect(found, BodymapAssetContract.allBucketsForSide(side).toSet());
    }
  });
}
