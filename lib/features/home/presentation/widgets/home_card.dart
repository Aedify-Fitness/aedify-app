import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';

/// Flat v2 card: surface fill, 1 px line, 20 px radius, no shadow.
class HomeCard extends StatelessWidget {
  const HomeCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.bordered = true,
    this.dashed = false,
    this.radius = AppRadius.card,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final bool bordered;
  final bool dashed;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final line = context.semanticColors.line;
    final solidBorder = bordered && !dashed;
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) content = InkWell(onTap: onTap, child: content);
    final card = Material(
      color: color ?? context.colorScheme.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: solidBorder ? BorderSide(color: line) : BorderSide.none,
      ),
      child: content,
    );
    if (!dashed) return card;
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(
        color: line,
        strokeWidth: AppSizing.divider,
        dashWidth: AppSizing.homeDashLength,
        gapWidth: AppSizing.homeDashGap,
        borderRadius: radius,
      ),
      child: card,
    );
  }
}

/// Two equal-height tiles side by side; stacks them when text is scaled up so
/// labels and large numbers never break mid-word.
class HomeTilePair extends StatelessWidget {
  const HomeTilePair({super.key, required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    const base = AppFontSizes.label;
    if (MediaQuery.textScalerOf(context).scale(base) > base) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, AppWhiteSpace.hControlGap, second],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: first),
          AppWhiteSpace.wControlGap,
          Expanded(child: second),
        ],
      ),
    );
  }
}
