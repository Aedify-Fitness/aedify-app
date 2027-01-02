import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/application/generated_draft_controller.dart';
import 'package:aedify/features/ai_generation/application/generation_form_controller.dart';
import 'package:aedify/features/ai_generation/data/exercise_facts_reader.dart';
import 'package:aedify/features/ai_generation/data/generated_draft_saver.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

abstract final class GenerationProviders {
  static final facts = Provider<ExerciseFactsReader>(
    (ref) => ExerciseFactsReader(ref.read(AppProviders.appDatabaseProvider)),
  );

  static final saver = Provider<GeneratedDraftSaver>(
    (ref) => GeneratedDraftSaver(
      workouts: ref.read(AppProviders.savedWorkoutRepositoryProvider),
      programmes: ref.read(AppProviders.programmeRepositoryProvider),
      newId: const Uuid().v4,
    ),
  );

  static final form = AsyncNotifierProvider.autoDispose
      .family<GenerationFormController, GenerationForm?, GenerationEntry>(
        GenerationFormController.new,
      );

  /// The draft under review. Kept in memory until saved or discarded.
  static final draft =
      NotifierProvider<GeneratedDraftController, GeneratedDraftState>(
        GeneratedDraftController.new,
      );
}
