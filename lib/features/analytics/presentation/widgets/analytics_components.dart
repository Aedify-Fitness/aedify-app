import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_button_styles.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/app_bottom_navigation_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// True when the user's text size needs stacked Stats layouts.
abstract final class AnalyticsLayout {
  static bool largeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
      AppFontSizes.sm * AppStatsTokens.largeTextScale;
}

abstract final class AnalyticsStyles {
  static Color accent(BuildContext context) =>
      context.theme.brightness == Brightness.dark
      ? context.colorScheme.primary
      : context.colorScheme.secondary;
  static TextStyle body(BuildContext context) =>
      (context.theme.brightness == Brightness.dark
              ? AppTextStylesDark.bodyMd
              : AppTextStyles.bodyMd)
          .copyWith(color: context.colorScheme.onSurface);
  static TextStyle small(BuildContext context) =>
      (context.theme.brightness == Brightness.dark
              ? AppTextStylesDark.bodySm
              : AppTextStyles.bodySm)
          .copyWith(color: context.colorScheme.onSurfaceVariant);
  static TextStyle label(BuildContext context) =>
      (context.theme.brightness == Brightness.dark
              ? AppTextStylesDark.labelMd
              : AppTextStyles.labelMd)
          .copyWith(color: context.colorScheme.onSurface);
}

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({
    super.key,
    required this.children,
    required this.onRefresh,
    this.tabRoot = false,
  });
  final List<Widget> children;
  final Future<void> Function() onRefresh;

  /// Tab roots (Stats) sit lower under the status bar, like Plan and Library.
  final bool tabRoot;

  @override
  Widget build(BuildContext context) {
    final top = tabRoot
        ? (AppSizing.homeContentTopOffset - MediaQuery.paddingOf(context).top)
              .clamp(0.0, AppSizing.homeContentTopOffset)
              .toDouble()
        : AppSpacing.md;
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizing.analyticsMaxWidth,
            ),
            child: RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView.builder(
                key: const Key('analytics_scroll'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  left: AppSpacing.marginMobile,
                  right: AppSpacing.marginMobile,
                  top: top,
                  bottom: AppBottomNavigationScope.contentClearance(
                    context,
                    fallback:
                        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
                  ),
                ),
                itemCount: children.length,
                itemBuilder: (context, index) => Padding(
                  padding: EdgeInsets.only(
                    bottom: index == children.length - 1
                        ? AppSpacing.zero
                        : AppStatsTokens.sectionGap,
                  ),
                  child: children[index],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AnalyticsHeader extends StatelessWidget {
  const AnalyticsHeader({
    super.key,
    required this.title,
    required this.onRefresh,
    this.onBack,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final VoidCallback onRefresh;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          if (onBack != null)
            AnalyticsIconButton(
              asset: OutlinedSvgAssets.arrowLeft,
              label: AppStrings.backLabel,
              onPressed: onBack!,
            ),
          Expanded(
            child: Text(
              title,
              style:
                  (context.theme.brightness == Brightness.dark
                          ? AppTextStylesDark.headlineLgMobile
                          : AppTextStyles.headlineLgMobile)
                      .copyWith(color: context.colorScheme.onSurface),
            ),
          ),
          AnalyticsIconButton(
            asset: OutlinedSvgAssets.arrowPath,
            label: AnalyticsStrings.refresh,
            onPressed: onRefresh,
          ),
        ],
      ),
      if (subtitle != null) ...[
        AppWhiteSpace.hSm,
        Text(subtitle!, style: AnalyticsStyles.small(context)),
      ],
    ],
  );
}

class AnalyticsIconButton extends StatelessWidget {
  const AnalyticsIconButton({
    super.key,
    required this.asset,
    required this.label,
    required this.onPressed,
  });
  final String asset;
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSpacing.xxl,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: SvgPicture.asset(
        asset,
        width: AppSizing.iconMd,
        height: AppSizing.iconMd,
        colorFilter: ColorFilter.mode(
          context.colorScheme.onSurfaceVariant,
          BlendMode.srcIn,
        ),
      ),
    ),
  );
}

/// v2 card: surface fill, hairline border, 22 radius.
class AnalyticsPanel extends StatelessWidget {
  const AnalyticsPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppStatsTokens.cardPadding),
    this.radius = AppStatsTokens.cardRadius,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colorScheme.surfaceContainerLowest,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: context.semanticColors.line),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class AnalyticsSectionTitle extends StatelessWidget {
  const AnalyticsSectionTitle(this.title, {super.key, this.trailing});
  final String title;

  /// Right-aligned caption or link, baseline-aligned with the title.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      title,
      style: AppTextStyles.titleMd.copyWith(
        fontFamily: AppTextStyles.interTight,
        color: context.colorScheme.onSurface,
      ),
    );
    if (trailing == null) return Semantics(header: true, child: text);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      children: [
        Semantics(header: true, child: text),
        trailing!,
      ],
    );
  }
}

/// Small grey caption used beside section titles and under cards.
class AnalyticsCaption extends StatelessWidget {
  const AnalyticsCaption(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTextStyles.labelXs.copyWith(
      fontWeight: FontWeight.w400,
      color: context.colorScheme.onSurfaceVariant,
    ),
  );
}

/// Accent text link (Show all records, See all).
class AnalyticsLink extends StatelessWidget {
  const AnalyticsLink({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(
        AppSizing.minTouchTarget,
        AppStatsTokens.linkHeight,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      foregroundColor: context.semanticColors.blueText,
      textStyle: AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.sm),
    ),
    child: Text(label),
  );
}

/// Three-way range control (4 weeks / 12 weeks / All time).
class AnalyticsRangePicker extends StatelessWidget {
  const AnalyticsRangePicker({
    super.key,
    required this.range,
    required this.onChanged,
    this.keyPrefix = 'analytics_range',
  });
  final AnalyticsRange range;
  final ValueChanged<AnalyticsRange> onChanged;

  /// Option keys are `<keyPrefix>_<range name>`.
  final String keyPrefix;
  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      container: true,
      label: StatsStrings.rangeLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.semanticColors.surface2,
          borderRadius: BorderRadius.circular(AppStatsTokens.rangeRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppStatsTokens.segmentPadding),
          child: IntrinsicHeight(
            child: Flex(
              direction: AnalyticsLayout.largeText(context)
                  ? Axis.vertical
                  : Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final option in AnalyticsRange.values)
                  Flexible(
                    // Flex 0 when stacked: a column in a scroll view
                    // cannot hold flexible children.
                    flex: AnalyticsLayout.largeText(context) ? 0 : 1,
                    fit: FlexFit.tight,
                    child: Semantics(
                      selected: option == range,
                      inMutuallyExclusiveGroup: true,
                      button: true,
                      child: Material(
                        key: ValueKey('${keyPrefix}_${option.name}'),
                        color: option == range
                            ? cs.surfaceContainerLowest
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(
                          AppStatsTokens.rangeItemRadius,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => onChanged(option),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppStatsTokens.rangeHeight,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.xs,
                              ),
                              child: Center(
                                child: Text(
                                  AnalyticsFormat.range(option),
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.labelMd.copyWith(
                                    fontSize: AppFontSizes.sm,
                                    color: option == range
                                        ? cs.onSurface
                                        : cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AnalyticsMessage extends StatelessWidget {
  const AnalyticsMessage({
    super.key,
    required this.message,
    this.title,
    this.action,
    this.onAction,
    this.error = false,
  });
  final String message;
  final String? title;
  final String? action;
  final VoidCallback? onAction;
  final bool error;
  @override
  Widget build(BuildContext context) => AnalyticsPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          AnalyticsSectionTitle(title!),
          AppWhiteSpace.hSm,
        ],
        Text(
          message,
          style: AnalyticsStyles.body(
            context,
          ).copyWith(color: error ? context.colorScheme.error : null),
        ),
        if (action != null && onAction != null) ...[
          AppWhiteSpace.hMd,
          FilledButton(
            style: AppButtonStyles.primary(
              context,
              minimumHeight: AppSpacing.xxl,
            ),
            onPressed: onAction,
            child: Text(action!),
          ),
        ],
      ],
    ),
  );
}

class AnalyticsMetric extends StatelessWidget {
  const AnalyticsMetric({super.key, required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: AppSizing.metricTileMinWidth),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: AppTextStyles.headlineMd.copyWith(
            color: context.colorScheme.onSurface,
          ),
        ),
        AppWhiteSpace.hXs,
        Text(label, style: AnalyticsStyles.small(context)),
      ],
    ),
  );
}

class AnalyticsLoading extends StatelessWidget {
  const AnalyticsLoading({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
    child: Center(
      child: CircularProgressIndicator(semanticsLabel: AppStrings.loading),
    ),
  );
}

/// Small rounded label: record kinds, PR badges, evidence reasons.
class AnalyticsTag extends StatelessWidget {
  const AnalyticsTag(this.label, {super.key, this.ember = false});
  final String label;

  /// Ember tint for records and PRs; neutral otherwise.
  final bool ember;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ember
            ? semantic.emberSoft
            : context.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppStatsTokens.pillRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppStatsTokens.pillHorizontal,
          vertical: AppStatsTokens.pillVertical,
        ),
        child: Text(
          label,
          style: AppTextStyles.labelXs.copyWith(
            fontSize: AppFontSizes.tag,
            fontWeight: FontWeight.w600,
            color: ember ? semantic.ember : context.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

/// Minimal polyline for small trend previews (exercise rows, measurements).
class AnalyticsSparkline extends StatelessWidget {
  const AnalyticsSparkline({
    super.key,
    required this.values,
    required this.color,
    required this.width,
    required this.height,
    required this.strokeWidth,
    this.endDotRadius,
  });
  final List<double> values;
  final Color color;
  final double width;
  final double height;
  final double strokeWidth;
  final double? endDotRadius;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SparklinePainter(
          values: values,
          color: color,
          strokeWidth: strokeWidth,
          endDotRadius: endDotRadius,
        ),
      ),
    ),
  );
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.color,
    required this.strokeWidth,
    this.endDotRadius,
  });
  final List<double> values;
  final Color color;
  final double strokeWidth;
  final double? endDotRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final finite = values.where((value) => value.isFinite).toList();
    if (finite.length < 2) return;
    final low = finite.reduce((a, b) => a < b ? a : b);
    final high = finite.reduce((a, b) => a > b ? a : b);
    final span = high - low;
    final inset = (endDotRadius ?? strokeWidth / 2) + strokeWidth / 2;
    final width = size.width - inset * 2;
    final height = size.height - inset * 2;
    Offset point(int index) => Offset(
      inset + width * index / (finite.length - 1),
      inset + (span == 0 ? height / 2 : height * (high - finite[index]) / span),
    );
    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < finite.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (endDotRadius case final radius?) {
      canvas.drawCircle(
        point(finite.length - 1),
        radius,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.values != values ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.endDotRadius != endDotRadius;
}
