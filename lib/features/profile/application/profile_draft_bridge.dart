import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';

/// Converts between the profile draft and the onboarding draft, so the
/// Profile sheets can reuse the onboarding step widgets.
class ProfileDraftBridge {
  ProfileDraftBridge._();

  static OnboardingDraft toOnboarding(ProfileEditDraft draft) {
    return OnboardingDraft(
      displayName: draft.displayName,
      sex: draft.sex,
      dateOfBirth: draft.dateOfBirth,
      experienceLevel: draft.experienceLevel,
      goals: draft.goals,
      trainingDaysPerWeek: draft.trainingDaysPerWeek,
      trainingDays: draft.trainingDays,
      targetSessionLengthMinutes: draft.targetSessionLengthMinutes,
      equipmentAccess: draft.equipmentAccess,
      preferredUnits: draft.preferredUnits,
      heightCm: draft.heightCm,
      bodyweightKg: draft.bodyweightKg,
      bench1RmKg: draft.bench1RmKg,
      squat1RmKg: draft.squat1RmKg,
      deadlift1RmKg: draft.deadlift1RmKg,
      limitations: draft.injuriesLimitations,
      notes: draft.otherNotes,
      favoriteExerciseIds: draft.favoriteExerciseIds,
      substitutedExerciseIds: draft.substitutedExerciseIds,
    );
  }

  /// [draft] as a profile draft. Units fall back to [base]'s, since the
  /// profile always has units.
  static ProfileEditDraft toProfile(
    OnboardingDraft draft,
    ProfileEditDraft base,
  ) {
    return ProfileEditDraft(
      displayName: draft.displayName,
      sex: draft.sex,
      dateOfBirth: draft.dateOfBirth,
      experienceLevel: draft.experienceLevel,
      goals: draft.goals,
      trainingDaysPerWeek: draft.trainingDaysPerWeek,
      trainingDays: draft.trainingDays,
      targetSessionLengthMinutes: draft.targetSessionLengthMinutes,
      equipmentAccess: draft.equipmentAccess,
      preferredUnits: draft.preferredUnits ?? base.preferredUnits,
      heightCm: draft.heightCm,
      bodyweightKg: draft.bodyweightKg,
      bench1RmKg: draft.bench1RmKg,
      squat1RmKg: draft.squat1RmKg,
      deadlift1RmKg: draft.deadlift1RmKg,
      injuriesLimitations: draft.limitations,
      otherNotes: draft.notes,
      favoriteExerciseIds: draft.favoriteExerciseIds,
      substitutedExerciseIds: draft.substitutedExerciseIds,
    );
  }
}
