import 'package:aedify/app/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The person's own note on an exercise, shown in the workout screen.
abstract final class RunnerExerciseNotes {
  static final provider = FutureProvider.autoDispose.family<String?, int>(
    (ref, exerciseId) => ref
        .read(AppProviders.exerciseNotesRepositoryProvider)
        .getNotes(exerciseId),
  );
}
