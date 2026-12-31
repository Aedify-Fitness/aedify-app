enum PreferenceKey {
  onboardingCompleted('onboarding_completed'),
  hasSeenOnboardingIntro('has_seen_onboarding_intro'),
  lastSelectedTab('last_selected_tab'),
  themeMode('theme_mode'),
  lastOpenedLibraryFilter('last_opened_library_filter'),
  featureFlagOverrides('feature_flag_overrides'),

  /// Session id of the workout last paused on purpose (Pause / Pause and
  /// leave), so the launch recovery prompt can skip it.
  pausedWorkoutSessionId('paused_workout_session_id'),

  /// Whether the phone vibrates when a rest countdown runs out.
  vibrateOnRestEnd('vibrate_on_rest_end'),

  /// Whether a sound plays when a rest countdown runs out.
  soundOnRestEnd('sound_on_rest_end'),

  /// Set once the app has asked Android for exact alarms, so it never
  /// asks again.
  restAlarmPermissionAsked('rest_alarm_permission_asked'),

  /// Video gender and angle last chosen for each exercise, as JSON.
  exerciseViewChoices('exercise_view_choices'),

  /// File names of the reference files left out of AI requests, as JSON.
  excludedReferenceFiles('excluded_reference_files'),

  /// Which training reminders are on, and their time, as JSON.
  trainingReminders('training_reminders'),

  /// Exercise ids already covered by a plateau alert, as JSON.
  notifiedPlateaus('notified_plateaus');

  final String key;
  const PreferenceKey(this.key);
}
