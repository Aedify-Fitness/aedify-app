import 'dart:ui';

import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:path_parsing/path_parsing.dart';

/// Tappable muscle outlines read from a body-map SVG, so a tap on the
/// figure can be turned into the muscle under the finger.
class BodymapHitRegions {
  BodymapHitRegions._(this.viewBox, this._regions);

  /// Parses each `<path id="…" d="…">` whose id is in [mapping].
  factory BodymapHitRegions.parse(
    String svg,
    Map<String, BodymapBucket> mapping,
  ) {
    final regions = <(Path, BodymapBucket)>[];
    for (final match in _pathPattern.allMatches(svg)) {
      final bucket = mapping[match.group(1)];
      final data = _dPattern.firstMatch(match.group(2)!)?.group(1);
      if (bucket == null || data == null) continue;
      final proxy = _PathBuilder();
      writeSvgPathDataToPath(data, proxy);
      regions.add((proxy.path, bucket));
    }
    return BodymapHitRegions._(_viewBox(svg), regions);
  }

  /// The SVG's own coordinate space.
  final Rect viewBox;
  final List<(Path, BodymapBucket)> _regions;

  /// The muscle at [position] in a box of [size] that shows the whole
  /// figure centred (`BoxFit.contain`), or null.
  BodymapBucket? hit(Offset position, Size size) {
    if (viewBox.isEmpty || size.isEmpty) return null;
    final scale = (size.width / viewBox.width) < (size.height / viewBox.height)
        ? size.width / viewBox.width
        : size.height / viewBox.height;
    final drawn = Size(viewBox.width * scale, viewBox.height * scale);
    final origin = Offset(
      (size.width - drawn.width) / 2,
      (size.height - drawn.height) / 2,
    );
    final point = (position - origin) / scale + viewBox.topLeft;
    // Later paths are drawn on top, so they win where outlines overlap.
    for (final (path, bucket) in _regions.reversed) {
      if (path.contains(point)) return bucket;
    }
    return null;
  }

  static final _pathPattern = RegExp(r'<path id="([\w]+)"([^>]*?)/?>');
  static final _dPattern = RegExp(r'\sd="([^"]*)"');
  static final _viewBoxPattern = RegExp(r'viewBox="([^"]*)"');

  static Rect _viewBox(String svg) {
    final values = _viewBoxPattern
        .firstMatch(svg)
        ?.group(1)
        ?.trim()
        .split(RegExp(r'[\s,]+'))
        .map(double.tryParse)
        .toList();
    if (values == null || values.length != 4 || values.contains(null)) {
      return Rect.zero;
    }
    return Rect.fromLTWH(values[0]!, values[1]!, values[2]!, values[3]!);
  }
}

class _PathBuilder extends PathProxy {
  final path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => path.close();
}
