import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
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
    return AppDialog(
      icon: OutlinedSvgAssets.scale,
      title: DialogStrings.logBodyweight,
      message: units.hasError
          ? AppErrorStrings.analyticsLoadFailed
          : AppStrings.loading,
      actions: [
        if (units.hasError)
          AppDialogAction(
            label: AppStrings.retry,
            style: AppDialogActionStyle.primary,
            onPressed: () {
              ref.invalidate(AppProviders.profileControllerProvider);
              ref.invalidate(AnalyticsViewProviders.unitsProvider);
            },
          ),
        AppDialogAction(
          label: AppStrings.cancel,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
