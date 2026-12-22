import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/workout_execution/domain/log_workout_overview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Data for the Log a workout page. Each source is optional: a failure in
/// one hides that part of the page instead of failing the whole page.
abstract final class LogWorkoutProviders {
  /// How many recent sessions the page offers to repeat.
  static const recentLimit = 3;

  static final overview = FutureProvider.autoDispose<LogWorkoutOverview>((
    ref,
  ) async {
    final active = await _optional(
      () => ref.watch(AppProviders.activeWorkoutSessionProvider.future),
    );
    final scheduled = active == null ? await _scheduled(ref) : null;
    final saved = await _optional(
      () =>
          ref.watch(AppProviders.savedWorkoutLibraryControllerProvider.future),
    );
    final history = await _optional(
      () => ref.watch(AppProviders.workoutHistoryControllerProvider.future),
    );
    final recent = [...?history?.items]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return LogWorkoutOverview(
      activeSession: active == null
          ? null
          : LogWorkoutActiveSession(
              sessionId: active.sessionId,
              name: active.name,
            ),
      scheduled: scheduled,
      savedWorkoutCount: saved?.errorCode == null ? saved?.items.length : null,
      recent: [
        for (final item in recent.take(recentLimit))
          LogWorkoutRecent(
            sessionId: item.sessionId,
            name: item.name,
            completedAt: item.completedAt,
            durationSeconds: item.durationSeconds,
          ),
      ],
    );
  });

  static Future<LogWorkoutScheduled?> _scheduled(Ref ref) async {
    final library = await _optional(
      () => ref.watch(AppProviders.programmeLibraryControllerProvider.future),
    );
    final programme = library?.items.where((item) => item.active).firstOrNull;
    if (programme == null) return null;
    final sync = await _optional(
      () => ref.watch(AppProviders.programmeSyncProvider(programme.id).future),
    );
    final workoutId = sync?.resolution.todayWorkoutId;
    if (sync == null || workoutId == null) return null;
    final workout = sync.aggregate.workouts
        .where((entry) => entry.id == workoutId)
        .firstOrNull;
    return LogWorkoutScheduled(
      programId: programme.id,
      workoutId: workoutId,
      name: workout?.name ?? programme.name,
    );
  }

  static Future<T?> _optional<T>(Future<T> Function() load) async {
    try {
      return await load();
    } on Object {
      return null;
    }
  }
}
