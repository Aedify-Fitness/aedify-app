/// Catalogue identities for the three optional profile max lifts.
enum ProfileStrengthLift {
  bench('known_1rm_1', 4, 1),
  squat('known_1rm_5', 8, 5),
  deadlift('known_1rm_6', 39, 6);

  const ProfileStrengthLift(
    this.anchorId,
    this.exerciseId,
    this.legacyExerciseId,
  );

  // Row identities remain stable when correcting the original placeholder IDs.
  final String anchorId;
  final int exerciseId;
  final int legacyExerciseId;
}
