import 'dart:io';
import 'dart:ui';

import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/shared/constants/svg_assets_bodymap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const palette = BodymapFigurePalette(
    primaryFill: Color(0xFF1F5BFF),
    primaryStroke: Color(0xFF1C4FE6),
    secondaryFill: Color(0xFFEEEAFF),
    secondaryStroke: Color(0xFF5B3FD6),
    idleFill: Color(0xFFF6F7F9),
    idleStroke: Color(0x7356607A),
  );

  String pathFor(String svg, String id) =>
      RegExp('<path id="$id"[^>]*/>').firstMatch(svg)!.group(0)!;

  test('colours primary, secondary and idle regions on the front', () {
    final svg = BodymapFigure.recolour(
      svg: File(BodymapSvgAssets.front).readAsStringSync(),
      side: BodymapViewSide.front,
      primary: {BodymapBucket.shoulders},
      secondary: {BodymapBucket.chest},
      palette: palette,
    );
    for (final id in ['shoulders_l', 'shoulders_r']) {
      expect(pathFor(svg, id), contains('fill="#1f5bff"'));
      expect(pathFor(svg, id), contains('stroke="#1c4fe6"'));
    }
    expect(pathFor(svg, 'chest'), contains('fill="#eeeaff"'));
    expect(pathFor(svg, 'quads_l'), contains('fill="#f6f7f9"'));
    expect(pathFor(svg, 'quads_l'), contains('stroke-opacity="0.451"'));
    // Original grey paint is replaced, not duplicated.
    expect(svg, isNot(contains('#e0e0e0')));
    expect(RegExp('<path ').allMatches(svg).length, 17);
  });

  test('back traps count as back, like the dataset', () {
    final svg = BodymapFigure.recolour(
      svg: File(BodymapSvgAssets.back).readAsStringSync(),
      side: BodymapViewSide.back,
      primary: {BodymapBucket.back},
      secondary: const {},
      palette: palette,
    );
    expect(pathFor(svg, 'traps'), contains('fill="#1f5bff"'));
    expect(pathFor(svg, 'shoulders_l'), contains('fill="#f6f7f9"'));
    expect(pathFor(svg, 'glutes_l'), contains('fill="#f6f7f9"'));
  });

  test('best side follows the selected muscles, front on a tie', () {
    expect(
      BodymapFigure.bestSide({BodymapBucket.chest}, const {}),
      BodymapViewSide.front,
    );
    expect(
      BodymapFigure.bestSide({BodymapBucket.glutes}, {BodymapBucket.quads}),
      BodymapViewSide.back,
    );
    expect(BodymapFigure.bestSide(const {}, const {}), BodymapViewSide.front);
  });
}
