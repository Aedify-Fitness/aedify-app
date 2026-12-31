import 'dart:async';
import 'dart:convert';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/daos/workout_session_dao.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/features/notifications/data/training_reminder_context_reader.dart';
import 'package:aedify/features/notifications/data/training_reminder_scheduler.dart';
import 'package:aedify/features/notifications/domain/training_reminder.dart';
import 'package:aedify/features/notifications/domain/training_reminder_planner.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/features/plateau_detection/domain/plateau_evaluation.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TrainingReminderStatus {
  off,
  ready,
  appDisabled,
  permissionDenied,
  failed,
}

class TrainingReminderView {
  const TrainingReminderView({
    required this.settings,
    this.status = TrainingReminderStatus.off,
  });

  final TrainingReminderSettings settings;
  final TrainingReminderStatus status;
}

abstract final class TrainingReminderProviders {
  static final reader = Provider(
    (ref) => TrainingReminderContextReader(
      database: ref.watch(AppProviders.appDatabaseProvider),
      programmes: ref.watch(AppProviders.programmeRepositoryProvider),
      profiles: ref.watch(AppProviders.profileRepositoryProvider),
      resolver: TodayWorkoutResolver(
        sessionDao: WorkoutSessionDao(
          ref.watch(AppProviders.appDatabaseProvider),
        ),
      ),
    ),
  );
  static final scheduler = Provider<TrainingReminderScheduler>((ref) {
    final scheduler = LocalTrainingReminderScheduler();
    ref.onDispose(() => unawaited(scheduler.dispose()));
    return scheduler;
  });
  static final controller =
      AsyncNotifierProvider<TrainingReminderController, TrainingReminderView>(
        TrainingReminderController.new,
        retry: (_, _) => null,
      );
}

/// Keeps the phone's scheduled reminders in step with the user's choices,
/// programme and logs.
class TrainingReminderController extends AsyncNotifier<TrainingReminderView> {
  static final _logger = AppLogger(name: 'TrainingReminderController');

  /// Several rows change when a workout is saved; one refresh covers them.
  static const _settle = Duration(milliseconds: 500);

  Timer? _debounce;
  Future<void> _tail = Future.value();

  @override
  Future<TrainingReminderView> build() async {
    final changes = ref
        .watch(TrainingReminderProviders.reader)
        .watchChanges()
        .listen((_) {
          _debounce?.cancel();
          _debounce = Timer(_settle, () => unawaited(refresh()));
        });
    ref.onDispose(() {
      _debounce?.cancel();
      unawaited(changes.cancel());
    });
    return _apply(await _load());
  }

  Future<TrainingReminderSettings> _load() async =>
      TrainingReminderSettings.decode(
        await ref
            .read(AppProviders.preferencesServiceProvider)
            .getString(PreferenceKey.trainingReminders),
      );

  /// Plans everything again, for example after the date changed.
  Future<void> refresh() => _serial(() async {
    if (!ref.mounted) return;
    final view = await _apply(await _load());
    if (ref.mounted) state = AsyncData(view);
  });

  Future<void> setEnabled(TrainingReminderType type, {required bool on}) =>
      _change(
        (settings) => settings.copyWith(
          enabled: on
              ? {...settings.enabled, type}
              : settings.enabled.difference({type}),
        ),
        request: on,
        // Plateaus the user already knows about shouldn't alert right away.
        before: on && type == TrainingReminderType.plateau
            ? _rememberCurrentPlateaus
            : null,
      );

  Future<void> setMinutes(int minutes) =>
      _change((settings) => settings.copyWith(minutes: minutes));

  Future<void> _change(
    TrainingReminderSettings Function(TrainingReminderSettings) edit, {
    bool request = false,
    Future<void> Function()? before,
  }) => _serial(() async {
    await before?.call();
    final next = edit(await _load());
    await ref
        .read(AppProviders.preferencesServiceProvider)
        .setString(PreferenceKey.trainingReminders, next.encode());
    final view = await _apply(next, request: request);
    if (ref.mounted) state = AsyncData(view);
  });

  Future<void> _serial(Future<void> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<TrainingReminderView> _apply(
    TrainingReminderSettings settings, {
    bool request = false,
  }) async {
    final scheduler = ref.read(TrainingReminderProviders.scheduler);
    final reader = ref.read(TrainingReminderProviders.reader);
    TrainingReminderView view(TrainingReminderStatus status) =>
        TrainingReminderView(settings: settings, status: status);
    try {
      if (settings.enabled.isEmpty) {
        await scheduler.replace(const []);
        return view(TrainingReminderStatus.off);
      }
      if (!await reader.notificationsAllowed()) {
        await scheduler.replace(const []);
        return view(TrainingReminderStatus.appDisabled);
      }
      if (!await scheduler.permission(request: request)) {
        await scheduler.replace(const []);
        return view(TrainingReminderStatus.permissionDenied);
      }
      final now = ref.read(PlateauProviders.clockProvider)();
      await scheduler.replace(
        TrainingReminderPlanner.plan(
          settings: settings,
          context: await reader.read(now),
          now: now,
        ),
      );
      return view(TrainingReminderStatus.ready);
    } catch (error) {
      _logger.error('_apply failed — ${error.runtimeType}');
      return view(TrainingReminderStatus.failed);
    }
  }

  /// Alerts once for each lift that newly stalled (FR-7.1.4).
  Future<void> onPlateaus(List<PlateauEvaluation> evaluations) =>
      _serial(() async {
        final current = state.asData?.value;
        if (current == null ||
            current.status != TrainingReminderStatus.ready ||
            !current.settings.enabled.contains(TrainingReminderType.plateau)) {
          return;
        }
        final stalled = _stalled(evaluations);
        final known = await _knownPlateaus();
        if (stalled.length == known.length && known.containsAll(stalled)) {
          return;
        }
        await _savePlateaus(stalled);
        if (stalled.difference(known).isEmpty) return;
        try {
          await ref
              .read(TrainingReminderProviders.scheduler)
              .show(TrainingReminderType.plateau);
        } catch (error) {
          _logger.error('onPlateaus failed — ${error.runtimeType}');
        }
      });

  Future<void> _rememberCurrentPlateaus() async => _savePlateaus(
    _stalled(await ref.read(PlateauProviders.evaluationsProvider.future)),
  );

  static Set<int> _stalled(List<PlateauEvaluation> evaluations) => {
    for (final evaluation in evaluations)
      if (evaluation.outcome == PlateauOutcome.plateau ||
          evaluation.outcome == PlateauOutcome.dismissed)
        evaluation.exerciseId,
  };

  Future<Set<int>> _knownPlateaus() async {
    final text = await ref
        .read(AppProviders.preferencesServiceProvider)
        .getString(PreferenceKey.notifiedPlateaus);
    try {
      final ids = text == null ? null : jsonDecode(text);
      return ids is List ? ids.whereType<int>().toSet() : {};
    } on FormatException {
      return {};
    }
  }

  Future<void> _savePlateaus(Set<int> ids) => ref
      .read(AppProviders.preferencesServiceProvider)
      .setString(PreferenceKey.notifiedPlateaus, jsonEncode(ids.toList()));
}
