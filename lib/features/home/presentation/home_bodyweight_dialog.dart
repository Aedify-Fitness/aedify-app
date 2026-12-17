import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_measurement_dialog.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Resolves saved units before reusing the measurement entry workflow.
class HomeBodyweightDialog extends ConsumerStatefulWidget {
  const HomeBodyweightDialog({super.key});

  @override
  ConsumerState<HomeBodyweightDialog> createState() =>
      _HomeBodyweightDialogState();
}

class _HomeBodyweightDialogState extends ConsumerState<HomeBodyweightDialog> {
  PreferredUnit? _entryUnit;

  @override
  Widget build(BuildContext context) {
    // Keep entered numbers bound to the units shown when entry started.
    if (_entryUnit case final unit?) {
      return AnalyticsMeasurementDialog(unit: unit, bodyweightOnly: true);
    }
    final units = ref.watch(AnalyticsViewProviders.unitsProvider);
    if (!units.hasError && !units.isLoading && units.hasValue) {
      _entryUnit = units.requireValue;
      return AnalyticsMeasurementDialog(
        unit: units.requireValue,
        bodyweightOnly: true,
      );
    }
    return AlertDialog(
      title: const Text(AppStrings.bodyweight),
      content: Text(
        units.hasError
            ? AppErrorStrings.analyticsLoadFailed
            : AppStrings.loading,
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: const Text(AppStrings.cancel),
        ),
        if (units.hasError)
          TextButton(
            onPressed: () {
              ref.invalidate(AppProviders.profileControllerProvider);
              ref.invalidate(AnalyticsViewProviders.unitsProvider);
            },
            child: const Text(AppStrings.retry),
          ),
      ],
    );
  }
}
