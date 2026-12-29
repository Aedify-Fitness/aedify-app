import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';

/// Text for the New exercise / Edit exercise page (design CustomExercise).
abstract final class CustomExerciseStrings {
  static const newTitle = 'New exercise';
  static const editTitle = 'Edit exercise';
  static const demoPlaceholder = 'Demo photo or video';
  static const demoBadge = 'Optional · stays on device';
  static const demoVideo = 'Demo video';
  static const demoSheetTitle = 'Demo photo or video';
  static const demoSheetSubtitle =
      'Kept on this phone only. It is never shared, exported or sent to AI.';
  static const takePhoto = 'Take photo';
  static const choosePhoto = 'Choose photo';
  static const recordVideo = 'Record video';
  static const chooseVideo = 'Choose video';
  static const removeDemo = 'Remove demo';
  static const demoDenied =
      'Aedify needs permission to use the camera or photos.';
  static const demoUnavailable = 'Could not open the camera or photos.';
  static const demoTooLarge =
      'That file is too large. Photos can be up to 25 MB and videos up to '
      '100 MB.';
  static const demoSaveFailed =
      'Could not store the demo photo or video. Try another file.';
  static const nameHint = 'Exercise name';
  static const strength = 'Strength';
  static const cardio = 'Cardio';
  static const mobility = 'Mobility';
  static const musclesWorked = 'Muscles worked';
  static const editOnBodyMap = 'Edit on body map';
  static const musclesEmpty = 'Tap to choose the muscles this works.';
  static const musclesSheetSubtitle =
      'Primary muscles do most of the work. Secondary muscles help.';
  static const primaryHint = 'Choose at least one.';
  static const done = 'Done';
  static const equipment = 'Equipment';
  static const pickOne = 'Pick one';
  static const bodyweight = 'Bodyweight';
  static const howYouLogIt = 'How you log it';
  static const compound = 'Compound';
  static const isolation = 'Isolation';
  static const oneSide = 'One side';
  static const unilateral = 'Unilateral';
  static const instructions = 'Instructions';
  static const optional = 'Optional';
  static const addStep = '+ Add step';
  static const stepHint = 'Describe this step';
  static const removeStep = 'Remove step';
  static const previewInLibrary = 'Preview in your library';
  static const previewNamePlaceholder = 'Your exercise';
  static const custom = 'Custom';
  static const deleteExercise = 'Delete exercise';

  static String step(int number) => 'Step $number';

  static String bodyFigure({
    required List<String> primary,
    required List<String> secondary,
  }) {
    if (primary.isEmpty && secondary.isEmpty) return 'No muscles selected';
    return [
      if (primary.isNotEmpty) '${primary.join(', ')} selected as primary',
      if (secondary.isNotEmpty) '${secondary.join(', ')} as secondary',
    ].join(', ');
  }

  static String modality(ExerciseModality modality) => switch (modality) {
    ExerciseModality.strength => strength,
    ExerciseModality.cardio => cardio,
    ExerciseModality.flexibility => mobility,
    ExerciseModality.recovery => 'Recovery',
  };

  static String mechanic(ExerciseMechanic mechanic) => switch (mechanic) {
    ExerciseMechanic.compound => compound,
    ExerciseMechanic.isolation => isolation,
  };

  static String loggingTitle(ExerciseLoggingType type) => switch (type) {
    ExerciseLoggingType.repsWeight => 'Weight × reps',
    ExerciseLoggingType.repsOnly => 'Reps only',
    ExerciseLoggingType.duration => 'Time',
    ExerciseLoggingType.distance => AppStrings.distance,
    ExerciseLoggingType.durationWeight => 'Weight × time',
  };

  static String loggingExample(
    ExerciseLoggingType type, {
    required bool metric,
  }) => switch (type) {
    ExerciseLoggingType.repsWeight => metric ? '80 kg × 8' : '175 lb × 8',
    ExerciseLoggingType.repsOnly => '12 reps',
    ExerciseLoggingType.duration => '0:45',
    ExerciseLoggingType.distance => metric ? '400 m' : '440 yd',
    ExerciseLoggingType.durationWeight =>
      metric ? '20 kg × 0:45' : '45 lb × 0:45',
  };
}
