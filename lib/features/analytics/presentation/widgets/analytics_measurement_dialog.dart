import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_insights_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_insights.dart';
import 'package:aedify/features/analytics/domain/analytics_query_failure.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Shared canonical-unit measurement entry used by Stats and Home.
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
  late final _fields = {
    for (final metric in BodyMetric.values)
      if (!widget.bodyweightOnly || metric.isWeight)
        metric: TextEditingController(),
  };
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    for (final text in _fields.values) {
      text.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final values = <BodyMetric, double>{};
    for (final entry in _fields.entries) {
      if (entry.value.text.trim().isEmpty) continue;
      final parsed = double.tryParse(entry.value.text.trim());
      final canonical = parsed == null
          ? null
          : entry.key.isPercent
          ? parsed
          : entry.key.isWeight
          ? widget.unit.toCanonicalWeight(parsed)
          : widget.unit.toCanonicalHeight(parsed);
      if (canonical == null ||
          !canonical.isFinite ||
          canonical <= 0 ||
          (entry.key.isPercent && canonical > 100)) {
        setState(() => _error = AppErrorStrings.analyticsMeasurementInvalid);
        return;
      }
      values[entry.key] = canonical;
    }
    if (values.isEmpty) {
      setState(() => _error = AppErrorStrings.analyticsMeasurementInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(AnalyticsInsightsProviders.controller.notifier)
          .record(values);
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
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.marginMobile,
        vertical: AppSpacing.lg,
      ),
      title: Text(
        widget.bodyweightOnly
            ? AppStrings.weight
            : AnalyticsStrings.recordMeasurement,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.bodyweightOnly
                ? AnalyticsStrings.recordedNow
                : AnalyticsStrings.measuredToday,
          ),
          AppWhiteSpace.hMd,
          for (final metric in _fields.keys) ...[
            TextField(
              key: ValueKey('measurement_${metric.name}'),
              controller: _fields[metric],
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: AnalyticsStrings.metric(metric),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                suffixText: metric.isPercent
                    ? AnalyticsStrings.percentUnit
                    : metric.isWeight
                    ? widget.unit.weightUnit
                    : widget.unit.heightUnit,
              ),
            ),
            AppWhiteSpace.hSm,
          ],
          if (_error != null) Semantics(liveRegion: true, child: Text(_error!)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => context.pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          key: const ValueKey('measurement_save'),
          onPressed: _busy ? null : _save,
          child: const Text(AppStrings.save),
        ),
      ],
    ),
  );
}
