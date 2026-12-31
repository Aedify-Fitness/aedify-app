import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/lift_log/application/workout_history_providers.dart';
import 'package:aedify/features/workout_execution/domain/session_complete_summary.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/presentation/session_complete_strings.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_complete_layout.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_feel_card.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_note_card.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// End-of-session summary when the user finished before every set was done.
class FinishEarlySessionCompleteScreen extends ConsumerWidget {
  const FinishEarlySessionCompleteScreen({super.key, required this.session});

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
    return SessionCompleteScaffold(
      onDone: () => context.pop(),
      children: [
        SessionCompleteHero(
          overline: SessionCompleteStrings.finishedEarly,
          headline: session.name,
          supporting: SessionCompleteStrings.exercisesDone(
            summary.completedExercises,
            summary.totalExercises,
          ),
        ),
        SessionCompleteStatTiles(
          stats: SessionCompleteStatTiles.standard(
            summary,
            unit,
            count: SessionCompleteStat(
              SessionCompleteStrings.exercises,
              SessionCompleteStrings.fraction(
                summary.completedExercises,
                summary.totalExercises,
              ),
            ),
          ),
        ),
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
        Text(
          AppStrings.recoveryIsProgress(summary.completionPercent),
          key: const ValueKey<String>('session_complete_recovery_note'),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySm.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
