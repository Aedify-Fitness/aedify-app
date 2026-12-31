import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/application/personal_record_providers.dart';
import 'package:aedify/features/lift_log/application/workout_history_providers.dart';
import 'package:aedify/features/workout_execution/domain/session_complete_summary.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/presentation/session_complete_strings.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_complete_layout.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_feel_card.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_note_card.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// End-of-session summary for a fully finished workout.
class WorkoutCompleteScreen extends ConsumerWidget {
  const WorkoutCompleteScreen({super.key, required this.session});

  final WorkoutRunnerSessionViewData session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session =
        ref
            .watch(
              WorkoutHistoryProviders.completedSessionProvider(
                this.session.sessionId,
              ),
            )
            .asData
            ?.value ??
        this.session;
    final unit =
        ref
            .watch(AppProviders.profileControllerProvider)
            .asData
            ?.value
            .profile
            ?.preferredUnits ??
        PreferredUnit.metric;
    final summary = SessionCompleteSummary.from(session);
    final history =
        ref
            .watch(PersonalRecordProviders.recordsProvider(null))
            .asData
            ?.value
            .history ??
        const [];
    final records = SessionRecordEntry.fromHistory(
      history: history,
      sessionId: session.sessionId,
      exercises: session.exercises,
      unit: unit,
    );
    return SessionCompleteScaffold(
      onDone: () => context.pop(),
      children: [
        SessionCompleteHero(
          headline: records.isEmpty
              ? session.name
              : SessionCompleteStrings.newRecords(records.length),
          supporting: records.isEmpty ? null : session.name,
        ),
        SessionCompleteStatTiles(
          stats: SessionCompleteStatTiles.standard(
            summary,
            unit,
            count: SessionCompleteStat(
              SessionCompleteStrings.sets,
              '${summary.completedSets}',
            ),
          ),
        ),
        if (records.isNotEmpty) SessionRecordsCard(records: records),
        SessionFeelCard(
          sessionId: session.sessionId,
          value: session.perceivedDifficulty,
        ),
        SessionNoteCard(sessionId: session.sessionId, value: session.notes),
        SessionExerciseSummary(
          exercises: session.exercises,
          unit: unit,
          onOpenHistory: () => context.pushNamed(
            AppRoutes.workoutHistoryDetail().name,
            pathParameters: {'sessionId': session.sessionId},
          ),
        ),
      ],
    );
  }
}
