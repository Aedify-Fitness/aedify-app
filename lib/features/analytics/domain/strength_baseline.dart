/// An explicitly entered max, independent of completed training evidence.
class StrengthBaseline {
  const StrengthBaseline({
    required this.exerciseId,
    required this.exerciseName,
    required this.weightKg,
    required this.recordedAt,
  });

  final int exerciseId;
  final String exerciseName;
  final double weightKg;
  final DateTime recordedAt;
}
