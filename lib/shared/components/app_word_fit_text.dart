import 'dart:math' as math;

import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A [Text] that never breaks inside a word. When its widest word is wider
/// than the line (long titles at large text sizes), the text is laid out
/// wider and drawn scaled down just enough for that word to fit; otherwise
/// it is a plain [Text].
///
/// It works inside intrinsic-sizing parents (IntrinsicHeight,
/// SliverFillRemaining…), unlike a LayoutBuilder.
class AppWordFitText extends StatelessWidget {
  const AppWordFitText(
    this.text, {
    super.key,
    required this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => _WordFit(
    text: text,
    style: style,
    textScaler: MediaQuery.textScalerOf(context),
    textDirection: Directionality.of(context),
    child: Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    ),
  );
}

class _WordFit extends SingleChildRenderObjectWidget {
  const _WordFit({
    required this.text,
    required this.style,
    required this.textScaler,
    required this.textDirection,
    required super.child,
  });

  final String text;
  final TextStyle style;
  final TextScaler textScaler;
  final TextDirection textDirection;

  @override
  _RenderWordFit createRenderObject(BuildContext context) => _RenderWordFit(
    text: text,
    style: style,
    textScaler: textScaler,
    textDirection: textDirection,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderWordFit renderObject) {
    renderObject.update(
      text: text,
      style: style,
      textScaler: textScaler,
      textDirection: textDirection,
    );
  }
}

class _RenderWordFit extends RenderProxyBox {
  _RenderWordFit({
    required String text,
    required TextStyle style,
    required TextScaler textScaler,
    required TextDirection textDirection,
  }) : _text = text,
       _style = style,
       _textScaler = textScaler,
       _textDirection = textDirection;

  String _text;
  TextStyle _style;
  TextScaler _textScaler;
  TextDirection _textDirection;
  double? _widestWord;
  double _scale = 1;

  void update({
    required String text,
    required TextStyle style,
    required TextScaler textScaler,
    required TextDirection textDirection,
  }) {
    if (text == _text &&
        style == _style &&
        textScaler == _textScaler &&
        textDirection == _textDirection) {
      return;
    }
    _text = text;
    _style = style;
    _textScaler = textScaler;
    _textDirection = textDirection;
    _widestWord = null;
    markNeedsLayout();
  }

  double get _widest {
    if (_widestWord case final width?) return width;
    final probe = TextPainter(
      textDirection: _textDirection,
      textScaler: _textScaler,
      maxLines: 1,
    );
    var widest = 0.0;
    for (final word in _text.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      probe
        ..text = TextSpan(text: word, style: _style)
        ..layout();
      widest = math.max(widest, probe.width);
    }
    probe.dispose();
    return _widestWord = widest;
  }

  /// Scale at which the widest word fits [maxWidth].
  double _scaleFor(double maxWidth) {
    if (!maxWidth.isFinite || maxWidth <= 0 || _widest <= maxWidth) return 1;
    return maxWidth / _widest * AppSizing.wordFitSafety;
  }

  BoxConstraints _childConstraints(BoxConstraints constraints, double scale) =>
      scale == 1
      ? constraints
      : BoxConstraints(
          minWidth: constraints.minWidth / scale,
          maxWidth: constraints.maxWidth / scale,
          minHeight: constraints.minHeight / scale,
          maxHeight: constraints.maxHeight / scale,
        );

  @override
  double computeMinIntrinsicHeight(double width) {
    final scale = _scaleFor(width);
    return (child?.getMinIntrinsicHeight(width / scale) ?? 0) * scale;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final scale = _scaleFor(width);
    return (child?.getMaxIntrinsicHeight(width / scale) ?? 0) * scale;
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final scale = _scaleFor(constraints.maxWidth);
    final size = child.getDryLayout(_childConstraints(constraints, scale));
    return constraints.constrain(size * scale);
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    _scale = _scaleFor(constraints.maxWidth);
    child.layout(_childConstraints(constraints, _scale), parentUsesSize: true);
    size = constraints.constrain(child.size * _scale);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    if (_scale == 1) {
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.diagonal3Values(_scale, _scale, 1),
      (context, offset) => context.paintChild(child!, offset),
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.scaleByDouble(_scale, _scale, 1, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintTransform(
      transform: Matrix4.diagonal3Values(_scale, _scale, 1),
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }
}
