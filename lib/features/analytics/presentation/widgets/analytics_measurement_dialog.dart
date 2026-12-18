import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_insights_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_insights.dart';
import 'package:aedify/features/analytics/domain/analytics_query_failure.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/analytics/presentation/widgets/stats_sheets.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Shared canonical-unit measurement entry used by Stats and Home: one
/// metric at a time, picked with chips (bodyweight only from Home).
class AnalyticsMeasurementDialog extends ConsumerStatefulWidget {
  const AnalyticsMeasurementDialog({
    super.key,
    required this.unit,
    this.bodyweightOnly = false,
  });
  final PreferredUnit unit;
  final bool bodyweightOnly;
  @override
  ConsumerState<AnalyticsMeasurementDialog> createState() =>
      _AnalyticsMeasurementDialogState();
}

class _AnalyticsMeasurementDialogState
    extends ConsumerState<AnalyticsMeasurementDialog> {
  final _text = TextEditingController();
  BodyMetric _metric = BodyMetric.bodyweightKg;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String get _unitLabel => _metric.isPercent
      ? AnalyticsStrings.percentUnit
      : _metric.isWeight
      ? widget.unit.weightUnit
      : widget.unit.heightUnit;

  void _pick(BodyMetric metric) {
    if (metric == _metric) return;
    setState(() {
      _metric = metric;
      _text.clear();
      _error = null;
    });
  }

  Future<void> _save() async {
    final parsed = double.tryParse(_text.text.trim());
    final canonical = parsed == null
        ? null
        : _metric.isPercent
        ? parsed
        : _metric.isWeight
        ? widget.unit.toCanonicalWeight(parsed)
        : widget.unit.toCanonicalHeight(parsed);
    if (canonical == null ||
        !canonical.isFinite ||
        canonical <= 0 ||
        (_metric.isPercent && canonical > 100)) {
      setState(() => _error = AppErrorStrings.analyticsMeasurementInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(AnalyticsInsightsProviders.controller.notifier).record({
        _metric: canonical,
      });
      if (mounted) context.pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error == AnalyticsQueryFailure.invalidMeasurement
              ? AppErrorStrings.analyticsMeasurementInvalid
              : AppErrorStrings.analyticsMeasurementFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        backgroundColor: cs.surfaceContainerLowest,
        insetPadding: const EdgeInsets.all(AppStatsTokens.dialogInset),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppStatsTokens.dialogRadius),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppStatsTokens.dialogPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: AppStatsTokens.dialogIconSize,
                  height: AppStatsTokens.dialogIconSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(
                      AppStatsTokens.dialogIconRadius,
                    ),
                  ),
                  child: SvgPicture.asset(
                    OutlinedSvgAssets.ruler,
                    width: AppSizing.iconMd,
                    height: AppSizing.iconMd,
                    colorFilter: ColorFilter.mode(
                      cs.onPrimary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              AppWhiteSpace.hMd,
              Semantics(
                header: true,
                child: Text(
                  widget.bodyweightOnly
                      ? AppStrings.weight
                      : StatsStrings.addMeasurement,
                  style: AppTextStyles.headlineMd.copyWith(color: cs.onSurface),
                ),
              ),
              AppWhiteSpace.hXs,
              Text(
                widget.bodyweightOnly
                    ? AnalyticsStrings.recordedNow
                    : StatsStrings.measurementSubtitle,
                style: AppTextStyles.bodySm.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              if (!widget.bodyweightOnly) ...[
                AppWhiteSpace.hMd,
                Wrap(
                  spacing: AppStatsTokens.measurementChipGap,
                  runSpacing: AppStatsTokens.measurementChipGap,
                  children: [
                    for (final metric in BodyMetric.values)
                      _MetricChip(
                        metric: metric,
                        selected: metric == _metric,
                        onTap: _busy ? null : () => _pick(metric),
                      ),
                  ],
                ),
              ],
              AppWhiteSpace.hMd,
              Text(
                AnalyticsStrings.metric(_metric),
                style: AppTextStyles.labelSm.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              AppWhiteSpace.hSm,
              TextField(
                key: ValueKey('measurement_${_metric.name}'),
                controller: _text,
                enabled: !_busy,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppTextStyles.titleMd.copyWith(color: cs.onSurface),
                decoration: InputDecoration(
                  constraints: const BoxConstraints(
                    minHeight: AppStatsTokens.inputHeight,
                  ),
                  suffixText: _unitLabel,
                  suffixStyle: AppTextStyles.labelMd.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: cs.surface,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppStatsTokens.inputRadius,
                    ),
                    borderSide: BorderSide(color: semantic.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppStatsTokens.inputRadius,
                    ),
                    borderSide: BorderSide(
                      color: cs.primary,
                      width: AppStatsTokens.inputBorder,
                    ),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppStatsTokens.inputRadius,
                    ),
                    borderSide: BorderSide(color: semantic.line),
                  ),
                ),
                onSubmitted: (_) => _busy ? null : _save(),
              ),
              if (_error != null) ...[
                AppWhiteSpace.hSm,
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: AppTextStyles.bodySm.copyWith(color: cs.error),
                  ),
                ),
              ],
              AppWhiteSpace.hLg,
              FilledButton(
                key: const ValueKey('measurement_save'),
                style: StatsButtons.primary(context),
                onPressed: _busy ? null : _save,
                child: const Text(AppStrings.save),
              ),
              AppWhiteSpace.hSm,
              FilledButton(
                key: const ValueKey('measurement_cancel'),
                style: StatsButtons.secondary(context).copyWith(
                  minimumSize: const WidgetStatePropertyAll(
                    Size.fromHeight(AppStatsTokens.secondaryButtonHeight),
                  ),
                ),
                onPressed: _busy ? null : () => context.pop(),
                child: const Text(AppStrings.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.metric,
    required this.selected,
    required this.onTap,
  });
  final BodyMetric metric;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        key: ValueKey('measurement_chip_${metric.name}'),
        color: selected ? cs.onSurface : context.semanticColors.surface2,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppStatsTokens.measurementChipHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.compact,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                AnalyticsStrings.metric(metric),
                style: AppTextStyles.labelSm.copyWith(
                  color: selected ? cs.surface : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
