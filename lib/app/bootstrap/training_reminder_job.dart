import 'dart:async';

import 'package:aedify/app/bootstrap/app_bootstrap.dart';
import 'package:aedify/app/bootstrap/controllers/bootstrap_controller.dart';
import 'package:aedify/app/guard/guard_state.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/router/app_router.dart';
import 'package:aedify/features/notifications/application/training_reminder_controller.dart';
import 'package:aedify/features/notifications/domain/training_reminder.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps training reminders current while the app runs, and opens the right
/// screen when one is tapped.
abstract final class TrainingReminderJob {
  static final provider = Provider.autoDispose<void>((ref) {
    final ready = ref.watch(
      AppBootstrap.controllerProvider.select(
        (state) => state.phase == StartupPhase.success,
      ),
    );
    final onboarded =
        ref.watch(AppProviders.onboardingStatusProvider).asData?.value ==
        OnboardingStatus.complete;
    if (!ready || !onboarded) return;

    final controller = TrainingReminderProviders.controller;
    final taps = ref.watch(TrainingReminderProviders.scheduler).taps.listen((
      type,
    ) {
      if (!ref.mounted) return;
      final route = type == TrainingReminderType.plateau
          ? AppRoutes.analytics()
          : AppRoutes.home();
      ref.read(AppRouter.appRouterProvider).goNamed(route.name);
    });
    ref.onDispose(() => unawaited(taps.cancel()));

    final alertsOnPlateau = ref.watch(
      controller.select(
        (view) =>
            view.asData?.value.settings.enabled.contains(
              TrainingReminderType.plateau,
            ) ??
            false,
      ),
    );
    if (alertsOnPlateau) {
      ref.listen(PlateauProviders.evaluationsProvider, (_, next) {
        final evaluations = next.asData?.value;
        if (evaluations != null) {
          unawaited(ref.read(controller.notifier).onPlateaus(evaluations));
        }
      }, fireImmediately: true);
    }

    final lifecycle = AppLifecycleListener(
      onResume: () {
        if (ref.mounted) unawaited(ref.read(controller.notifier).refresh());
      },
    );
    ref.onDispose(lifecycle.dispose);
  });
}
