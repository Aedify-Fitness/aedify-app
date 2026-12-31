import 'package:aedify/features/bodymap/data/bodymap_asset_contract.dart';
import 'package:aedify/features/bodymap/domain/bodymap_body.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_hit_regions.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Colours for a [BodymapFigure]: primary, secondary and idle regions.
class BodymapFigurePalette {
  const BodymapFigurePalette({
    required this.primaryFill,
    required this.primaryStroke,
    required this.secondaryFill,
    required this.secondaryStroke,
    required this.idleFill,
    required this.idleStroke,
  });

  factory BodymapFigurePalette.of(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    return BodymapFigurePalette(
      primaryFill: scheme.primary,
      primaryStroke: semantic.blueText,
      secondaryFill: semantic.irisSoft,
      secondaryStroke: semantic.iris,
      idleFill: scheme.surface,
      idleStroke: scheme.onSurfaceVariant.withValues(
        alpha: BodymapFigure.idleStrokeOpacity,
      ),
    );
  }

  final Color primaryFill;
  final Color primaryStroke;
  final Color secondaryFill;
  final Color secondaryStroke;
  final Color idleFill;
  final Color idleStroke;
}

/// Body outline with primary muscles in blue and secondary muscles in iris,
/// drawn from the app's generated body-map SVGs. Read-only unless [onTap]
/// is given; then tapping a muscle reports it.
class BodymapFigure extends StatefulWidget {
  const BodymapFigure({
    super.key,
    required this.side,
    this.body = BodymapBody.male,
    this.primary = const {},
    this.secondary = const {},
    this.width,
    this.height,
    this.semanticLabel,
    this.onTap,
  });

  /// Opacity of idle region outlines.
  static const double idleStrokeOpacity = 0.45;

  final BodymapViewSide side;
  final BodymapBody body;
  final Set<BodymapBucket> primary;
  final Set<BodymapBucket> secondary;
  final double? width;
  final double? height;
  final String? semanticLabel;

  /// Called with the muscle under a tap. Screen readers use chips instead.
  final ValueChanged<BodymapBucket>? onTap;

  /// The side that shows more of the selected muscles; front on a tie.
  static BodymapViewSide bestSide(
    Set<BodymapBucket> primary,
    Set<BodymapBucket> secondary,
  ) {
    int score(BodymapViewSide side) {
      final buckets = BodymapAssetContract.mappingForSide(side).values.toSet();
      return primary.where(buckets.contains).length * 2 +
          secondary.where(buckets.contains).length;
    }

    return score(BodymapViewSide.back) > score(BodymapViewSide.front)
        ? BodymapViewSide.back
        : BodymapViewSide.front;
  }

  /// Recolours each mapped `<path id="…">` in [svg].
  static String recolour({
    required String svg,
    required BodymapViewSide side,
    required Set<BodymapBucket> primary,
    required Set<BodymapBucket> secondary,
    required BodymapFigurePalette palette,
  }) {
    final mapping = BodymapAssetContract.mappingForSide(side);
    return svg.replaceAllMapped(_pathPattern, (match) {
      final bucket = mapping[match.group(1)];
      final (fill, stroke) = switch (bucket) {
        final b? when primary.contains(b) => (
          palette.primaryFill,
          palette.primaryStroke,
        ),
        final b? when secondary.contains(b) => (
          palette.secondaryFill,
          palette.secondaryStroke,
        ),
        _ => (palette.idleFill, palette.idleStroke),
      };
      final attributes = match
          .group(2)!
          .replaceAll(_paintAttributes, '')
          .trimRight();
      return '<path id="${match.group(1)}"$attributes '
          '${_paint('fill', fill)} ${_paint('stroke', stroke)}/>';
    });
  }

  static final _pathPattern = RegExp(r'<path id="([\w]+)"([^>]*?)\s*/>');
  static final _paintAttributes = RegExp(
    r'\s(fill|stroke|fill-opacity|stroke-opacity)="[^"]*"',
  );

  static String _paint(String name, Color color) {
    final hex = color.toARGB32().toRadixString(16).padLeft(8, '0');
    return '$name="#${hex.substring(2)}" '
        '$name-opacity="${color.a.toStringAsFixed(3)}"';
  }

  @override
  State<BodymapFigure> createState() => _BodymapFigureState();
}

class _BodymapFigureState extends State<BodymapFigure> {
  /// Loaded SVG text by asset path, shared by every figure.
  static final Map<String, String> _loaded = {};

  /// Parsed tap regions by asset path, shared by every figure.
  static final Map<String, BodymapHitRegions> _regions = {};
  late Future<String> _svg;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _svg = _load();
  }

  @override
  void didUpdateWidget(BodymapFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.side != widget.side || oldWidget.body != widget.body) {
      _svg = _load();
    }
  }

  Future<String> _load() {
    final path = BodymapAssetContract.assetPathForSide(
      widget.side,
      body: widget.body,
    );
    if (_loaded[path] case final svg?) return SynchronousFuture(svg);
    return DefaultAssetBundle.of(
      context,
    ).loadString(path).then((svg) => _loaded[path] = svg);
  }

  @override
  Widget build(BuildContext context) {
    final palette = BodymapFigurePalette.of(context);
    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: FutureBuilder<String>(
          future: _svg,
          builder: (context, snapshot) {
            final svg = snapshot.data;
            if (svg == null) return const SizedBox.shrink();
            final picture = SvgPicture.string(
              BodymapFigure.recolour(
                svg: svg,
                side: widget.side,
                primary: widget.primary,
                secondary: widget.secondary,
                palette: palette,
              ),
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            );
            final onTap = widget.onTap;
            if (onTap == null) return picture;
            final path = BodymapAssetContract.assetPathForSide(
              widget.side,
              body: widget.body,
            );
            final regions = _regions[path] ??= BodymapHitRegions.parse(
              svg,
              BodymapAssetContract.mappingForSide(widget.side),
            );
            return LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final bucket = regions.hit(
                    details.localPosition,
                    constraints.biggest,
                  );
                  if (bucket != null) onTap(bucket);
                },
                child: picture,
              ),
            );
          },
        ),
      ),
    );
  }
}
