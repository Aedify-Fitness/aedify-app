import 'package:aedify/features/bodymap/domain/bodymap_body.dart';
import 'package:aedify/shared/domain/exercise_video_angle.dart';
import 'package:aedify/shared/domain/exercise_video_gender.dart';

/// The demonstrator and camera angle shown for one exercise.
class ExerciseViewChoice {
  const ExerciseViewChoice({
    required this.gender,
    this.angle = ExerciseVideoAngle.front,
  });

  /// The default for a profile's body: that gender, from the front.
  factory ExerciseViewChoice.forBody(BodymapBody body) => ExerciseViewChoice(
    gender: body == BodymapBody.female
        ? ExerciseVideoGender.female
        : ExerciseVideoGender.male,
  );

  final ExerciseVideoGender gender;
  final ExerciseVideoAngle angle;

  BodymapBody get body => gender == ExerciseVideoGender.female
      ? BodymapBody.female
      : BodymapBody.male;

  String encode() => '${gender.dbValue}:${angle.dbValue}';

  static ExerciseViewChoice? decode(Object? value) {
    if (value is! String) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final gender = ExerciseVideoGender.values
        .where((item) => item.dbValue == parts.first)
        .firstOrNull;
    final angle = ExerciseVideoAngle.values
        .where((item) => item.dbValue == parts.last)
        .firstOrNull;
    return gender == null || angle == null
        ? null
        : ExerciseViewChoice(gender: gender, angle: angle);
  }

  @override
  bool operator ==(Object other) =>
      other is ExerciseViewChoice &&
      other.gender == gender &&
      other.angle == angle;

  @override
  int get hashCode => Object.hash(gender, angle);
}
