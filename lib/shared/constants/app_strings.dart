class AppStrings {
  static const progressStorage = 'Progress storage';
  static const progressStorageHint =
      'Saved media stays on this device. Storage totals include registered originals and derived files.';
  static const progressDeleteItem = 'Delete media';
  static const progressDeleteSession = 'Delete check-in';
  static const progressDeleteAll = 'Delete all progress media';
  static const progressDeleteItemConfirm =
      'Delete this media and its thumbnails or extracted frames from this device? If it is the last media in this check-in, its notes and measurements will also be removed. This cannot be undone.';
  static const progressDeleteSessionConfirm =
      'Delete this check-in, its photos, video, thumbnails, notes and measurements from this device? This cannot be undone.';
  static const progressDeleteAllConfirm =
      'Delete every saved progress check-in and its media, notes, measurements and reminder settings from this device? This cannot be undone.';
  static const progressDeleted = 'Progress media deleted.';
  static const progressDeletedPending =
      'Progress media removed from view. File cleanup is still pending.';
  static const progressSessionUnavailable =
      'This check-in is no longer available.';
  static const progressBackToTimeline = 'Back to check-ins';
  static const progressRetryCleanup = 'Retry cleanup';
  static String progressStorageSummary(int count, String size) => count == 1
      ? '1 saved check-in · $size'
      : '$count saved check-ins · $size';
  static String progressPendingSummary(int count, String size) => count == 1
      ? '1 file awaiting cleanup · $size'
      : '$count files awaiting cleanup · $size';
  static String progressSizeMiB(String size) => '$size MiB';

  static const progressReminderTitle = 'Check-in reminders';
  static const progressReminderPrompt =
      'When would you like your next check-in?';
  static const progressReminderHint =
      'Keep a rhythm that suits you. Reminders stay on this device.';
  static const progressReminderTwoWeeks = 'Every 2 weeks';
  static const progressReminderMonthly = 'Monthly';
  static const progressReminderThreeMonths = 'Every 3 months';
  static const progressReminderNoSession =
      'Save your first progress check-in to set a reminder.';
  static const progressReminderOff = 'Reminders are off.';
  static const progressReminderAppDisabled =
      'Reminders are paused. Enable Notifications in Settings and save your settings to resume.';
  static const progressReminderPermission =
      'Notifications are blocked. Allow Aedify notifications in device settings, then retry.';
  static const progressReminderUnsupported =
      'Local reminders are unavailable on this device.';
  static const progressReminderEnable = 'Allow notifications and apply';
  static const progressReminderApply = 'Apply reminder';
  static const progressReminderTake = 'Take progress media';
  static const progressReminderSnooze = 'Snooze 1 day';
  static const progressReminderSkip = 'Skip this reminder';
  static const progressReminderNotification = 'Time for a check-in.';
  static String progressReminderNext(String date) => 'Next check-in: $date';

  static const progressTimeline = 'Your check-ins';
  static const progressNewSession = 'New check-in';
  static const progressEmpty = 'A little perspective, over time.';
  static const progressEmptyHint =
      'Save your first photo or video check-in to start your private timeline.';
  static const progressNoMatches = 'No check-ins match these filters.';
  static const progressLocal = 'Photos, videos and notes stay on this device.';
  static const progressCompare = 'Compare check-ins';
  static const progressCompareHint =
      'Choose two different check-ins. Match the same view and similar lighting for a useful comparison.';
  static const progressBaselineLatest = 'Baseline vs latest';
  static const progressPreviousLatest = 'Previous vs latest';
  static const progressAnyTwo = 'Any two check-ins';
  static const progressBaseline = 'Baseline';
  static const progressSetBaseline = 'Use as baseline';
  static const progressBaselineSaved = 'Baseline updated.';
  static const progressCompareNeedsTwo =
      'Save another check-in to compare your progress.';
  static const progressNoPair =
      'This selection needs two different check-ins. Choose another comparison mode or two check-ins.';
  static const progressNoMatchingPose =
      'These check-ins have no matching photo views. You can still view each check-in separately.';
  static const progressFirstSession = 'First check-in';
  static const progressSecondSession = 'Second check-in';
  static const progressPhotos = 'Photos';
  static const progressMixed = 'Photos and video';
  static const progressPose = 'View';
  static const progressMediaType = 'Media type';
  static String progressDateRangeLabel(String first, String second) =>
      '$first – $second';
  static const progressDateRange = 'Date range';
  static const progressIncomplete = 'Partial photo set';
  static const progressComplete = 'Four-view photo set';
  static const progressEditNotes = 'Edit notes';
  static const refresh = 'Refresh';
  static const progressSavedVideoMuted = 'Playback starts muted.';
  static const progressPlayVideo = 'Play video';
  static const progressMeasurementSnapshot = 'Measurements at check-in';
  static const progressWaist = 'Waist';
  static const progressHips = 'Hips';
  static const progressLeftArm = 'Left arm';
  static const progressRightArm = 'Right arm';
  static const progressLeftThigh = 'Left thigh';
  static const progressRightThigh = 'Right thigh';
  static String progressSessionLabel(String date, String time, String type) =>
      '$date · $time · $type';
  static String progressMeasurement(String label, String value, String unit) =>
      '$label: $value $unit';

  static const progressVideoTitle = 'All-sides video';
  static const progressVideoHint =
      'Turn slowly to capture every side. Save a video on its own or with your photos.';
  static const progressVideoLimits =
      'Up to 100 MiB. Choose a 30- or 60-second limit before recording or importing.';
  static const progressVideoSource = 'Choose a video source';
  static const progressVideoAdd = 'Add video';
  static const progressVideoReplace = 'Replace video';
  static const progressVideoRemove = 'Remove video';
  static const progressVideoRecovered = 'A video was recovered';
  static const progressVideoRecoveredHint =
      'Confirm its original source, then review the preview before saving.';
  static const progressVideoRecoveredSource = 'Where did this video come from?';
  static const progressVideoReview = 'Review recovered video';
  static const progressVideoMuted =
      'Preview starts muted. Review it before saving.';
  static const progressVideoThumbnailMissing =
      'Thumbnail unavailable. You can still preview and save the video.';
  static const progressVideoPreparing = 'Preparing video preview…';
  static const progressMediaSave = 'Save progress media';
  static const progressMediaDiscard = 'Discard this progress media?';
  static String progressVideoLimitLabel(int seconds) => '$seconds-second limit';
  static String progressVideoDuration(int seconds) => '$seconds seconds';
  static const progressPhotoTitle = 'Progress photos';
  static const progressPhotoIntroduction = 'Your progress, in perspective.';
  static const progressPhotoDescription =
      'Capture the same views over time. Your media stays on this device.';
  static const progressPhotoGuidance =
      'Use similar lighting, clothing, camera distance and time of day.';
  static const progressPhotoPartialHint =
      'Four views are recommended. You can save a partial set.';
  static const progressPhotoBaselineHint =
      'Your first saved session becomes your baseline.';
  static const progressPhotoLeft = 'Left side';
  static const progressPhotoRight = 'Right side';
  static const progressPhotoAdd = 'Add photo';
  static const progressPhotoReplace = 'Replace photo';
  static const progressPhotoRemove = 'Remove photo';
  static const progressPhotoCamera = 'Camera';
  static const progressPhotoGallery = 'Photo library';
  static const progressPhotoSource = 'Choose a photo source';
  static const progressPhotoDetails = 'Session details';
  static const progressPhotoSave = 'Save progress photos';
  static const progressPhotoSaved = 'Saved on this device';
  static const progressPhotoSavedHint =
      'Your progress media and session details are saved privately.';
  static const progressPhotoCancelled =
      'No media selected. Your draft is unchanged.';
  static const progressPhotoDiscard = 'Discard these progress photos?';
  static const progressPhotoDiscardHint =
      'The unsaved media and session details will be removed from this draft.';
  static const progressPhotoWorking = 'Please wait…';
  static const progressPhotoRecovered = 'A photo was recovered';
  static const progressPhotoRecoveredHint =
      'Choose its view and original source before saving.';
  static const progressPhotoRecoveredSource = 'Where did this photo come from?';
  static const progressPhotoPreviewUnavailable = 'Preview unavailable';
  static String progressPhotoCount(int count) => '$count of 4 views';
  static String progressPhotoAction(String action, String pose) =>
      '$action: $pose';
  static String progressPhotoWeight(String unit) => 'Bodyweight ($unit)';
  AppStrings._();

  static String onboardingStepLabel(int currentStep, int totalSteps) =>
      'Step $currentStep of $totalSteps';

  static const save = 'Save';
  static const proceed = 'Proceed';
  static const home = 'Home';
  static const navLibrary = 'Library';
  static const navPlan = 'Plan';
  static const navAi = 'AI';
  static const navStats = 'Stats';
  static const goodMorning = 'Good morning';
  static const goodAfternoon = 'Good afternoon';
  static const goodEvening = 'Good evening';
  static const readyForSession = "Ready for your best session yet?";
  static const dayStreak = 'Day Streak';
  static const plateauAlert = 'Plateau Alert';
  static const scheduledToday = 'Scheduled Today';
  static const viewDetails = 'View Details';
  static const activeProgramLabel = 'Active Program';
  static const noActiveProgramme = 'No active programme';
  static const noActiveProgrammeHint =
      'Activate a programme to see today\u0027s scheduled workout.';
  static const browseProgrammes = 'Browse Programmes';
  static const restDay = 'Rest day — no workout scheduled today';
  static String sessionsRemainingThisWeek(int count) =>
      '$count ${count == 1 ? 'session' : 'sessions'} remaining this week';
  static String weekOf(int current, int total) => 'Week $current of $total';
  static const volumeThisWeek = 'Volume this week';
  static const generateWorkout = 'Generate\nWorkout';
  static const manualLog = 'Manual\nLog';
  static const logBodyweight = 'Log\nBodyweight';
  static const progressPhoto = 'Progress\nPhoto';
  static const comingSoon = 'Coming soon';
  static const appTitle = 'Aedify';
  static const sex = 'Sex';
  static const done = 'Done';
  static const createNew = 'Create New';
  static const dark = 'Dark';
  static const share = 'Share';
  static const goals = 'Goals';
  static const light = 'Light';
  static const notes = 'Notes';
  static const retry = 'Retry';
  static const quickActions = 'Quick Actions';
  static const sexMale = 'Male';
  static const system = 'System';
  static const import = 'Import';
  static const height = 'Height';
  static const filterAny = 'Any';
  static const aiChat = 'AI Chat';
  static const backLabel = 'Back';
  static const workout = 'Workout';
  static const logWorkout = 'Log a workout';
  static const profile = 'Profile';
  static const sharing = 'Sharing';
  static const filters = 'Filters';
  static const bodymap = 'Bodymap';
  static const enabled = 'Enabled';
  static const bodymapBack = 'Back';
  static const sexFemale = 'Female';
  static const liftLog = 'Lift Log';
  static const settings = 'Settings';
  static const download = 'Download';
  static const disabled = 'Disabled';
  static const bodymapFront = 'Front';
  static const metricUnits = 'Metric';
  static const squat1Rm = 'Squat 1RM';
  static const loading = 'Loading...';
  static const maxLifts = 'Max lifts';
  static const tryAgain = 'Try again';
  static const favorites = 'Favorites';
  static const metricWeightHint = '70';
  static const metricHeightUnit = 'cm';
  static const metricWeightUnit = 'kg';
  static const equipment = 'Equipment';
  static const analytics = 'Analytics';
  static const aiTrainer = 'AI Trainer';
  static const themeMode = 'Theme mode';
  static const metricHeightHint = '170';
  static const programmes = 'Programs';
  static const bodyweight = 'Bodyweight';
  static const imperialHeightHint = '67';
  static const imperialHeightUnit = 'in';
  static const exerciseVideos = 'Videos';
  static const getStarted = 'Get Started';
  static const imperialWeightHint = '154';
  static const aiSettings = 'AI settings';
  static const imperialUnits = 'Imperial';
  static const imperialWeightUnit = 'lbs';
  static const continueLabel = 'Continue';
  static const selectDate = 'Select date';
  static const selectDay = 'Select day';
  static const retryVideo = 'Retry video';
  static const aiDisabled = 'AI Disabled';
  static const diagnostics = 'Diagnostics';
  static const onboardingDaySingle = 'Day';
  static const skipForNow = 'Skip for now';
  static const filterModality = 'Modality';
  static const importImage = 'Import Image';
  static const appSettings = 'App settings';
  static const stopStepAudio = 'Stop audio';
  static const onboardingDayPlural = 'Days';
  static const bench1Rm = 'Bench press 1RM';
  static const saveProfile = 'Save profile';
  static const saveSettings = 'Save settings';
  static const deadlift1Rm = 'Deadlift 1RM';
  static const profileEdit = 'Edit profile';
  static const finishSetup = 'Finish setup';
  static const displayName = 'Display name';
  static const imageImport = 'Image Import';
  static const instructions = 'Instructions';
  static const filterEquipment = 'Equipment';
  static const dateOfBirth = 'Date of birth';
  static const draftBlocked = 'Unsaved Draft';
  static const exerciseLibraryRetry = 'Retry';
  static const trainingDays = 'Training days';
  static const muscleGroups = 'Muscle groups';
  static const clearFilters = 'Clear filters';
  static const filterDifficulty = 'Difficulty';
  static const onboardingReviewMinutes = 'min';
  static const notifications = 'Notifications';
  static const onboardingHintSessionMin = '45';
  static const onboardingLimitationHip = 'Hip';
  static const substitutions = 'Substitutions';
  static const favoriteExercises = 'Favorite exercises';
  static const onboardingPersonalDetailsTitle = 'Personal details';
  static const onboardingMaxLiftsTitle = 'Max Lifts (Optional)';
  static const onboardingReviewExercisesSelected = 'selected';
  static String onboardingExerciseOverflow(int count) => '$count selected';
  static const pageNotFound = 'Page Not Found';
  static const progressMedia = 'Progress Media';
  static const featureStatus = 'Feature status';
  static const exerciseAudio = 'Exercise audio';
  static const onboardingReviewEmptyValue = '—';
  static const sessionLength = 'Session length';
  static const exerciseLibrarySynced = 'Synced';
  static const favoritesOnly = 'Favorites only';
  static const noSubstituted = 'No Substituted';
  static const aiUnavailable = 'AI Unavailable';
  static const sexOther = 'Other';
  static const onboardingLimitationNone = 'None';
  static const playStepAudio = 'Play step audio';
  static const metricHeightLabel = 'Height (cm)';
  static const metricWeightLabel = 'Weight (kg)';
  static const onboardingLimitationKnee = 'Knee';
  static const onboardingLimitationNeck = 'Neck';
  static const filterMuscleGroup = 'Muscle Group';
  static const onboardingEquipmentBench = 'Bench';
  static const preferredUnits = 'Preferred units';
  static const aiUnsupported = 'AI Not Supported';
  static const exerciseLibrarySyncing = 'Syncing';
  static const importDisabled = 'Import Disabled';
  static const shareDisabled = 'Sharing Disabled';
  static const startingApp = 'Starting Aedify...';
  static const toggleFavorite = 'Toggle favorite';
  static const clearSelection = 'Clear selection';
  static const primaryMuscles = 'Primary muscles';
  static const externalImport = 'External Import';
  static const browseByMuscle = 'Browse by muscle';
  static const onboardingGoalsTitle = 'Your goals';
  static const onboardingLimitationWrist = 'Wrist';
  static const onboardingLimitationElbow = 'Elbow';
  static const onboardingLimitationAnkle = 'Ankle';
  static const byokSetup = 'Bring your own AI key';
  static const imperialHeightLabel = 'Height (in)';
  static const exerciseLibrary = 'Exercise Library';
  static const libraryHubSubtitle =
      'Exercises and workouts, ready when you are.';
  static String exerciseLibraryResults(int count) =>
      count == 1 ? '1 exercise' : '$count exercises';
  static const exerciseLibraryEmptyHint =
      'Try another exercise name or clear the selected filters.';
  static const experienceLevel = 'Experience level';
  static const strictRedaction = 'Strict redaction';
  static const imperialWeightLabel = 'Weight (lbs)';
  static const startupComplete = 'Startup complete.';
  static const profileEmpty = 'No profile data yet.';
  static const onboardingTitle = 'Welcome to Aedify';
  static const progressDisabled = 'Progress Disabled';
  static const onboardingEquipmentBarbell = 'Barbell';
  static const crashDiagnostics = 'Crash diagnostics';
  static const workoutExecution = 'Workout Execution';
  static const videoUnavailable = 'Video unavailable';
  static const searchExercises = 'Search exercises...';
  static const exerciseNotFound = 'Exercise not found.';
  static const onboardingGoalLoseWeight = 'Lose weight';
  static const exercisesSelected = 'exercises selected';
  static const noExercisesFound = 'No exercises found.';
  static const searchFailed = 'Search failed.';
  static const noExerciseVideos = 'No videos available.';
  static const onboardingGoalFlexibility = 'Flexibility';
  static const onboardingScheduleTitle = 'Your schedule';
  static const privacyAndStorage = 'Privacy and storage';
  static const audioGenerating = 'Preparing audio\u2026';
  static const workoutTimerSound = 'Workout timer sound';
  static const onboardingReviewDaysPerWeek = 'days/week';
  static const onboardingReviewTapToEdit = 'Tap to edit';
  static const onboardingReviewConfigured = 'Configured';
  static const onboardingLimitationShoulder = 'Shoulder';
  static const exerciseLibrarySyncStatus = 'Sync status';
  static const toggleSubstitution = 'Toggle substitution';
  static const onboardingEquipmentDumbbells = 'Dumbbells';
  static const onboardingGoalBuildMuscle = 'Build muscle';
  static const excludeSubstituted = 'Exclude substituted';
  static const exerciseLibraryVersion = 'Library version';
  static const exerciseLibraryNeverSynced = 'Never synced';
  static const onboardingWelcomeHeroLineTwo = 'Privately.';
  static const onboardingBodyMetricsTitle = 'Body metrics';
  static const onboardingReviewTitle = 'Review your setup';
  static const onboardingEquipmentSquatRack = 'Squat rack';
  static const onboardingEquipmentPullUpBar = 'Pull-up bar';
  static const onboardingLimitationLowerBack = 'Lower back';
  static const onboardingEquipmentKettlebell = 'Kettlebell';
  static const bodymapLoadFailed = 'Could not load bodymap.';
  static const onboardingReviewPlanTitle = 'Plan parameters';
  static const onboardingEquipmentNone = 'None / bodyweight';
  static const selectFavorites = 'Select favorite exercises';
  static const exerciseLibrarySyncFailedLabel = 'Sync failed';
  static const onboardingReviewAiTitle = 'Intelligence layer';
  static const onboardingNotesHint = 'Other notes (optional)';
  static const exerciseLibrarySchemaVersion = 'Schema version';
  static const onboardingUnitsTitle = 'Units and body metrics';
  static const exerciseLibraryExerciseCount = 'Exercise count';
  static const onboardingGoalGeneralFitness = 'General fitness';
  static const audioUnavailable = 'Audio playback unavailable.';
  static const onboardingReviewNotConfigured = 'Not configured';
  static const onboardingByokBenefitOptional = 'AI is optional';
  static const onboardingEquipmentTitle = 'Available equipment';
  static const onboardingWelcomeHeroLineOne = 'Build yourself.';
  static const exerciseLibraryStatus = 'Exercise library status';
  static const onboardingReviewProfileTitle = 'Training profile';
  static const onboardingEquipmentCableMachine = 'Cable machine';
  static const onboardingEquipmentSmithMachine = 'Smith machine';
  static const onboardingExperienceAdvanced = 'Advanced (2+ yr)';
  static const exerciseVideoLoadFailed = 'Could not load video.';
  static const onboardingExperienceBeginner = 'Beginner (0–6 mo)';
  static const onboardingCompleteSuccess = 'Onboarding complete!';
  static const injuriesAndLimitations = 'Injuries and limitations';
  static const selectSubstitutions = 'Select substitute exercises';
  static const onboardingByokBenefitPrivate = 'Private by default';
  static const onboardingEquipmentCardioMachine = 'Cardio machine';
  static const onboardingByokOptionalTitle = 'AI setup (optional)';
  static const onboardingWelcomeAiCardTitle = 'Intelligence layer';
  static const onboardingGoalIncreaseStrength = 'Increase strength';
  static const onboardingGoalImproveEndurance = 'Improve endurance';
  static const onboardingUnitsHint = 'Preferred measurement system';
  static const exerciseDetailLoadFailed = 'Could not load exercise.';
  static const startupFailed = 'Something went wrong during startup.';
  static const onboardingWelcomePrivacyTitle = 'Local-first protocol';
  static const onboardingExperienceTitle = 'Your training experience';
  static const onboardingEquipmentResistanceBands = 'Resistance bands';
  static const onboardingEquipmentGroupFoundation = 'Foundation setup';
  static const onboardingReviewRecoveryTitle = 'Constraints and notes';
  static const onboardingGoalsHint = 'What are your main fitness goals?';
  static const onboardingLimitationsTitle = 'Limitations and preferences';
  static const onboardingLimitationsHint = 'Any injuries or limitations?';
  static const onboardingInjuryFlagsTitle = 'Injury Flags & Sensitivity';
  static const onboardingInjuryFlagsDescription =
      'Tap on areas that require special attention or modifications during your workouts.';
  static const onboardingFavoriteExercisesPlaceholder = 'Add an exercise...';
  static const onboardingAvoidListTitle = 'Substitutions / Avoid List';
  static const onboardingAvoidExercisesPlaceholder =
      'Avoid certain movements...';
  static const onboardingOtherNotesTitle = 'Other Notes';
  static const onboardingOtherNotesPlaceholder =
      'Any specific health concerns, cardiovascular considerations, or general fitness goals you’d like to share?';
  static const onboardingNextStep = 'Next Step';
  static const pageNotFoundMessage = 'The requested page does not exist.';
  static const diagnosticsSummaryTitle = 'Redacted foundation diagnostics';
  static const shareDisabledMessage = 'Sharing is disabled for this build.';
  static const onboardingLoadFailed = 'Could not load the onboarding flow.';
  static const onboardingExperienceIntermediate = 'Intermediate (6 mo–2 yr)';
  static const onboardingExperienceHint = 'How long have you been training?';
  static const aiDisabledMessage = 'AI features are disabled for this build.';
  static const exerciseLibraryLoadFailed = 'Could not load exercise library.';
  static const onboardingEquipmentGroupMachines = 'Machines and conditioning';
  static const onboardingSessionLengthHint = 'Target session length (minutes)';
  static const onboardingWelcomeAiCardButton = 'Configure AI later in Settings';
  static const exerciseLibrarySyncInProgress = 'Loading exercise library\u2026';
  static const onboardingEquipmentGroupAccessories =
      'Accessories and small tools';
  static const onboardingByokBenefitBringYourOwnKey =
      'BYOK (Bring Your Own Key)';
  static const exerciseLibrarySyncRequired =
      'Exercise library download required';
  static const onboardingValidationRequired =
      'Please complete the required fields.';
  static const onboardingEquipmentHint =
      'What equipment do you have access to?';
  static const exerciseLibraryTapToDownload =
      'Tap to download the exercise library.';
  static const exerciseLibrarySyncFailed =
      'Could not update the exercise library.';
  static const onboardingReviewPreparing =
      'Review your selections before finishing.';
  static const onboardingWelcomePrivacyBulletThree =
      'Every choice stays editable after setup.';
  static const noExercisesForBodymap =
      'No exercises found for this muscle group.';
  static const onboardingWelcomePrivacyBulletOne =
      'Training profile and edits stay on-device.';
  static const progressDisabledMessage =
      'Progress media is disabled for this build.';
  static const secureStorageNotice =
      'API keys are stored only in secure storage.';
  static const profileUpdateMayAffectPrograms =
      'These changes may affect active programmes.';
  static const onboardingWelcomePrivacyBulletTwo =
      'AI remains optional and bring-your-own-key.';
  static const onboardingScheduleHint =
      'How many days per week do you plan to train?';
  static const importDisabledMessage =
      'Import features are disabled for this build.';
  static const localOnlyNotice =
      'Your profile and settings stay on this device.';
  static const diagnosticsDisabledMessage =
      'Developer diagnostics are disabled for this build.';
  static const aiUnsupportedMessage =
      'This AI capability is not available on your device.';
  static const onboardingEquipmentGroupMachinesDescription =
      'Select larger equipment you can access consistently.';
  static const onboardingExperienceBeginnerDescription =
      'Learning movement patterns and building consistency.';
  static const onboardingByokDescription =
      'You can add an AI provider API key later in Settings.';
  static const aiSettingsPlaceholderMessage =
      'AI provider setup will be available in a later update.';
  static const onboardingEquipmentDescription =
      'Choose the tools and spaces you can count on most weeks.';
  static const exerciseLibraryUpdateRequired =
      'Please update the app to use the latest exercise library.';
  static const offlineModeInfo =
      'Running in offline mode. Some features may be unavailable.';
  static const aiUnavailableMessage =
      'AI features require an API key. Please add one in Settings.';
  static const draftBlockedMessage =
      'Please save or discard your current draft before continuing.';
  static const onboardingWelcomeDescription =
      'Set up your profile to get personalized workout recommendations.';
  static const onboardingEquipmentGroupFoundationDescription =
      'The essentials that shape most strength and hypertrophy templates.';
  static const onboardingSessionLengthDescription =
      'Use a quick pick or enter a custom duration if your sessions vary.';
  static const onboardingExperienceIntermediateDescription =
      'Comfortable with structured progression and weekly training rhythm.';
  static const onboardingByokBenefitPrivateDescription =
      'Your training data stays on this device unless you explicitly choose to send context to your provider.';
  static const exerciseLibrarySyncUnavailableOffline =
      'Exercise library is unavailable offline until the first sync completes.';
  static const onboardingExperienceAdvancedDescription =
      'Experienced with higher workloads, technique work, and periodized plans.';
  static const onboardingGoalsDescription =
      'Select every pillar you want Aedify to emphasize when generating sessions.';
  static const onboardingByokBenefitBringYourOwnKeyDescription =
      'You control provider costs and model usage through your own API key.';
  static const onboardingScheduleDescription =
      'Set a weekly rhythm that feels realistic so the plan fits your actual life.';
  static const onboardingByokBenefitOptionalDescription =
      'Core Aedify features remain fully functional without AI connectivity.';
  static const onboardingEquipmentGroupAccessoriesDescription =
      'Flexible add-ons that broaden exercise variety without requiring a full gym.';
  static const onboardingBodyMetricsDescription =
      'Optional, but helpful if you want better exercise load and progression suggestions.';
  static const onboardingLimitationsDescription =
      'Flag anything we should protect, avoid, or work around when building your sessions.';
  static const onboardingUnitsDescription =
      'Pick your default system and add body metrics if you want more precise load suggestions.';
  static const onboardingReviewDescription =
      'Your high-performance protocol is ready for deployment. Please review the architectural synthesis below before initializing your workspace.';
  static const onboardingExperienceDescription =
      'Use your training age and priorities to tune progression, exercise complexity, and recovery.';
  static const onboardingWelcomeHeroDescription =
      'Your training profile stays local while Aedify shapes plans around your schedule, constraints, and goals.';
  static const onboardingWelcomeAiCardDescription =
      'Optionally connect your own provider later for AI-assisted planning while keeping privacy, zero telemetry, and full local control.';
  static const onboardingByokDetail =
      'Aedify works fully without AI. If you connect a provider later, your key stays in secure local storage and the coach remains completely optional.';
  static const onboardingWelcomeStepName = 'Welcome';
  static const onboardingCoreIdentityTitle = 'Core Identity';
  static const onboardingCoreIdentityDescription =
      'Help us personalize your experience with a few optional details.';
  static const onboardingCoreIdentityCardDescription =
      'Help us personalize your experience by providing these essential details.';
  static const onboardingCoreIdentitySexLabel = 'Biological Sex (optional)';
  static const onboardingMeasurementSystem = 'Measurement system';
  static const onboardingMetricChoice = 'Metric (kg/cm)';
  static const onboardingImperialChoice = 'Imperial (lb/in)';
  static const onboardingDateOfBirthHelper =
      'Your age is used for calculating metabolic benchmarks.';
  static const onboardingDisplayNamePrompt = 'What should we call you?';
  static const onboardingDisplayNameHint = 'e.g. Alex';
  static const onboardingInitializeSpace = 'Initialize space';
  static const onboardingWelcomePrivacyFooter =
      'No cloud harvesting. No tracking. Just you and your progress.';
  static const onboardingPrivateControlTitle = 'Private by design';
  static const onboardingPrivateControlDescription =
      'No tracking or hosted profile. Your progress stays under your control.';
  static const onboardingExperiencePathTitle = 'Define your path';
  static const onboardingExperiencePathDisplayTitle = 'Define your path';
  static const onboardingExperiencePathDescription =
      'Help us calibrate your training environment. Your journey is unique; your programme should be too.';
  static const onboardingExperienceNovice = 'Novice';
  static const onboardingExperienceNoviceDescription =
      'Building fundamentals. 0–1 years of consistent, structured training experience.';
  static const onboardingExperienceAdept = 'Adept';
  static const onboardingExperienceAdeptDescription =
      'Mastered the basics. 1–3 years of technical proficiency and volume management.';
  static const onboardingExperienceElite = 'Elite';
  static const onboardingExperienceEliteDescription =
      'High-performance focus. 3+ years of advanced specialization and intensity.';
  static const onboardingGrowthPillarsTitle = 'Primary growth pillars';
  static const onboardingGrowthPillarsHelper =
      'Select every goal that fits your current training vision.';
  static const onboardingGrowthPillarsVisionHelper =
      'Select all that align with your current 6-month vision.';
  static const onboardingMultiSelectEnabled = 'Multi-select enabled';
  static const onboardingRhythmTitle = 'Your rhythm';
  static const onboardingRhythmDescription =
      'Choose the weekdays you can train and a realistic session duration.';
  static const onboardingRhythmDisplayTitle = 'Your Rhythm';
  static const onboardingRhythmDisplayDescription =
      'Precision is the foundation of progress. Define your availability and session intensity to build a sustainable athletic habit.';
  static const onboardingWeeklyFrequencyDescription =
      'Which days can you commit to each week?';
  static const onboardingSessionDurationDescription =
      'Average time per workout.';
  static const onboardingTotalWeeklyLoad = 'Total weekly load';
  static const onboardingWeeklyFrequency = 'Weekly frequency';
  static const onboardingSessionDuration = 'Session duration';
  static const onboardingScheduleEndurance = 'Endurance';
  static const onboardingScheduleOptimal = 'Optimal';
  static const onboardingScheduleIntensity = 'Intensity';
  static const onboardingScheduleTip =
      'A schedule you can repeat consistently is more valuable than an aggressive plan you cannot sustain.';
  static const onboardingEstimatedTrainingVolume = 'Est. training volume';
  static const onboardingFatigueRisk = 'Fatigue risk';
  static const onboardingFatigueLow = 'Low';
  static const onboardingFatigueModerate = 'Moderate';
  static const onboardingFatigueHigh = 'High';
  static String onboardingHoursPerWeek(double hours) =>
      '${hours.toStringAsFixed(1)} hrs / week';
  static String onboardingScheduleHours(double hours) =>
      '${hours.toStringAsFixed(1)} hours';
  static String onboardingSelectedDayCount(int count) =>
      '$count ${count == 1 ? onboardingDaySingle : onboardingDayPlural} selected';
  static String onboardingScheduleReviewSummary(
    int count,
    int minutes,
    String weekdays,
  ) =>
      '$count ${count == 1 ? onboardingDaySingle : onboardingDayPlural} / week • '
      '$minutes min sessions\n$weekdays';
  static const onboardingGymEnvironmentTitle = 'Gym Environment';
  static const onboardingGymEnvironmentDescription =
      'Select the equipment you have access to. We’ll tailor your workout plans to match your available gear.';
  static const onboardingEquipmentGroupNone = 'No equipment';
  static const onboardingEquipmentBodyweightTitle = 'Bodyweight only';
  static const onboardingEquipmentBodyweightDescription =
      'Train at home or while travelling without external equipment.';
  static const onboardingEquipmentEssential = 'Essential';
  static const onboardingEquipmentHeavyLifts = 'Heavy lifts';
  static const onboardingEquipmentSupport = 'Support';
  static const onboardingEquipmentDumbbellsDescription =
      'Versatile weights for isolation and compound movements.';
  static const onboardingEquipmentBarbellDescription =
      'The standard for building strength and power.';
  static const onboardingEquipmentBenchDescription =
      'An adjustable surface for pressing and supported movements.';
  static const onboardingEquipmentKettlebellsDescription =
      'Useful for dynamic, functional strength.';
  static const onboardingEquipmentBandsDescription =
      'Portable resistance for mobility and activation.';
  static const onboardingEquipmentCableDescription =
      'Adjustable pulleys that maintain tension through each repetition.';
  static const onboardingEquipmentSmithDescription =
      'A guided barbell for added stability and control.';
  static const onboardingEquipmentSquatRackDescription =
      'A stable setup for squats, presses, and barbell work.';
  static const onboardingEquipmentPullUpBarDescription =
      'A dependable station for vertical pulling and core work.';
  static const onboardingEquipmentCardioDescription =
      'Treadmill, bike, rower, or similar conditioning equipment.';
  static const onboardingPrecisionConstraintsTitle = 'Precision constraints';
  static const onboardingPrecisionConstraintsDescription =
      'Tailor your experience by flagging physical limitations and defining your movement preferences for a safer, more effective routine.';
  static const onboardingSafetyFirst = 'Safety first';
  static const onboardingSafetyFirstDescription =
      'Aedify uses these constraints to suggest safer exercise alternatives and substitutions.';
  static const onboardingSensitiveDataLocal =
      'Limitations and health notes stay in local app storage on this device.';
  static const onboardingEliteBaselineTitle = 'Elite Baseline';
  static const onboardingEliteBaselineDescription =
      'Calibrate your physical profile. These metrics define your starting intensity and performance ratios.';
  static const onboardingEliteBaselineEyebrow = 'Onboarding: Step 7';
  static const onboardingMaxLiftsHelper =
      'Enter your current 1-Rep Max for power estimation.';
  static const onboardingImprovesAccuracy = 'Improves plan accuracy';
  static const onboardingBenchPressLabel = 'Bench Press';
  static const onboardingBackSquatLabel = 'Back Squat';
  static const onboardingDeadliftLabel = 'Deadlift';
  static const onboardingMetricZeroHint = '0';
  static String onboardingMetricRulerLabel(String metric) => '$metric ruler';
  static const onboardingIntelligenceLayerTitle = 'Intelligence Layer';
  static const onboardingIntelligenceLayerDescription =
      'Connect your preferred AI provider to enable optional AI-assisted workout and programme planning.';
  static const onboardingSelectProvider = 'Select Provider';
  static const onboardingConnectProvider = 'Connect to provider';
  static const onboardingOpenAiApiKeyLabel = 'OpenAI API Key';
  static const onboardingAnthropicApiKeyLabel = 'Anthropic API Key';
  static const onboardingGoogleApiKeyLabel = 'Google Gemini API Key';
  static const onboardingAnthropicApiKeyHint = 'sk-ant-api03-...';
  static const onboardingGoogleApiKeyHint = 'AIzaSy...';
  static const onboardingApiKeySecureHelper =
      'Your key is encrypted and stored locally on your device.';
  static const showApiKey = 'Show API key';
  static const hideApiKey = 'Hide API key';
  static const onboardingFinalReviewTitle = 'Review';
  static const onboardingInitializeWorkspace = 'INITIALIZE WORKSPACE';
  static const onboardingArchitecturePhase = 'ARCHITECTURE PHASE: DEPLOYMENT';
  static const onboardingReviewExperienceTitle = 'Experience & Level';
  static const onboardingReviewTierLabel = 'TIER';
  static const onboardingReviewFocusLabel = 'FOCUS';
  static const onboardingReviewDurationLabel = 'DURATION';
  static const onboardingReviewAiIntelligenceTitle =
      'AI Intelligence (Optional)';
  static const onboardingReviewAiOptionalDescription =
      'No AI provider connected. Core training features remain fully functional. Connect a provider later in Settings to enable optional AI assistance.';
  static const onboardingReviewAiConfiguredDescription =
      'Your provider is configured for optional AI assistance. Core training features continue to work locally without it.';
  static const onboardingReviewAiNotConfiguredStatus = 'STATUS: NOT CONFIGURED';
  static const onboardingReviewAiConfiguredStatus = 'STATUS: CONFIGURED';
  static const onboardingReviewScheduleTitle = 'Schedule';
  static const onboardingReviewScheduleLabel = 'TRAINING RHYTHM';
  static const onboardingReviewEquipmentTitle = 'Equipment';
  static const onboardingReviewEquipmentLabel = 'AVAILABLE SETUP';
  static const onboardingReviewMetricTitle = 'Metric Integration';
  static const onboardingReviewMetricDescription =
      'Your preferred units and optional baseline metrics are stored locally and remain editable after setup.';
  static const modify = 'Modify';
  static const update = 'Update';

  static String onboardingReviewExperienceTier(String experience) {
    final durationStart = experience.indexOf(' (');
    return durationStart == -1
        ? experience
        : experience.substring(0, durationStart);
  }

  static String onboardingReviewExperienceDuration(String experience) {
    final durationStart = experience.indexOf('(');
    final durationEnd = experience.lastIndexOf(')');
    if (durationStart == -1 || durationEnd <= durationStart) {
      return experience;
    }
    return experience.substring(durationStart + 1, durationEnd);
  }

  static String onboardingReviewScheduleValue(int days, int minutes) =>
      '$days ${days == 1 ? onboardingDaySingle : onboardingDayPlural} / week • '
      '$minutes min sessions';

  // BYOK
  static const byokSettings = 'AI provider setup';
  static const provider = 'Provider';
  static const model = 'Model';
  static const apiKey = 'API key';
  static const apiKeyHint = 'sk-...';
  static const saveKey = 'Save key';
  static const deleteKey = 'Delete key';
  static const deleteKeyConfirmation =
      'This will remove the provider configuration and stored key.';
  static const makeActive = 'Make active';
  static const active = 'Active';
  static const savedProviders = 'Saved providers';
  static const cancel = 'Cancel';
  static const keySaved = 'Key saved.';
  static const byokOnboardingSaved =
      'AI key saved. You can change this anytime in Settings.';
  static const skipAiForNow = 'Skip AI for now';
  static const estimatedCostPerWorkout = 'Est. cost: ';
  static const byokMoreCapableModelsHint = 'More capable models available';
  static const byokTestingKey = 'Testing key...';
  static const lessThan = '<';
  // Provider capability
  static const String providerCapabilityUnavailable =
      'Capability information is unavailable.';
  static const String providerTextOnly =
      'This provider supports text-only AI features.';
  static const String providerImageUnsupported =
      'This provider/model does not support image input.';
  static const String providerJsonUnsupported =
      'This provider/model does not support structured JSON/schema mode.';
  static const String providerOfflineBlocked =
      'This action requires network access.';
  static const String providerSetupRequired =
      'Set up an AI provider to use this feature.';
  static const String providerKeyRequired = 'Add an API key to continue.';
  static const editProvider = 'Edit provider';
  static const refreshCapabilities = 'Refresh capabilities';
  static const String providerCapabilityTitle = 'Provider Capability';
  static const String capabilityTextInput = 'Text Input';
  static const String capabilityImageInput = 'Image Input';
  static const String capabilityJsonSchemaMode = 'JSON Schema Mode';
  static const String capabilityStreaming = 'Streaming';
  static const String capabilityToolCalling = 'Tool Calling';
  static const String capabilityMaxContextTokens = 'Max Context Tokens';
  static const String capabilityMaxOutputTokens = 'Max Output Tokens';
  static const String capabilityMaxImagesPerRequest = 'Max Images Per Request';
  static const String capabilityLastChecked = 'Last Checked';

  // Workout builder
  static const workoutBuilder = 'Workout Builder';
  static const createNewWorkout = 'Create New Workout';
  static const createWorkout = 'Create workout';
  static const editWorkout = 'Edit workout';
  static const workoutBuilderSubtitle =
      'Add exercises and set targets for your templates.';
  static const workoutName = 'Workout name';
  static const workoutNameHint = 'Upper Body A';
  static const workoutFocus = 'Focus';
  static const workoutFocusHint = 'e.g. Upper body strength';
  static const exercisesLabel = 'Exercises';
  static const addExercise = 'Add exercise';
  static const addSet = 'Add set';
  static const removeExercise = 'Remove exercise';
  static const removeSet = 'Remove set';
  static const saveWorkout = 'Save workout';
  static const discardChanges = 'Discard changes';
  static const unsavedChanges = 'Unsaved changes';
  static const unsavedChangesMessage =
      'Discard your changes and leave this workout?';
  static const noExercisesAdded = 'No exercises added yet.';
  static const noExercisesAddedHint =
      'Add at least one exercise to build your workout.';
  static const workoutSaved = 'Workout saved.';
  static const workoutSaveFailed = 'Could not save the workout.';
  static const workoutLoadFailed = 'Could not load the workout.';
  static const invalidWorkout = 'Please fix the highlighted workout fields.';
  static const missingExerciseReference =
      'One or more exercises are no longer available.';
  static const workingSet = 'Working';
  static const warmupSet = 'Warm-up';
  static const reps = 'Reps';
  static const weight = 'Weight';
  static const rest = 'Rest';
  static const rpe = 'RPE';
  static const rir = 'RIR';
  static const duplicateExercise = 'Duplicate exercise';
  static const reorderExercises = 'Reorder exercises';
  static const setType = 'Set type';
  static const setTypeWarmup = 'Warm-up';
  static const setTypeWorking = 'Working';
  static const setTypeWarmupDescription =
      'Use warm-up sets to prepare before working sets.';
  static const setTypeWorkingDescription =
      'Working sets are your primary effort sets.';
  static const addWarmupSet = 'Add warm-up set';
  static const addWorkingSet = 'Add working set';
  static const warmupExcludedFromAnalytics =
      'Warm-up sets are logged and shown in history, but excluded from analytics later.';
  static const warmupSetDescription =
      'Use warm-up sets to prepare before working sets.';
  static const warmupSetsMustComeFirst =
      'Warm-up sets must come before working sets.';
  static const setTypeRequired = 'Please choose a valid set type.';
  static const skipped = 'Skipped';
  static const setNumberColumn = 'SET';
  static const setTypeColumn = 'TYPE';
  static const repsColumn = 'REPS';
  static const targetColumn = 'TARGET';
  static const coachNotes = "Coach's Notes for Exercise";
  static const coachNotesHint = 'Add coaching notes for this exercise...';
  static const builderProgress = 'Builder Progress';
  static const weeklySchedule = 'Weekly Schedule';
  static const trainingBlocks = 'Training Blocks';
  static const nextTrainingBlocks = 'Next: Training Blocks';
  static const nextWeeklySchedule = 'Next: Weekly Schedule';
  static const addTrainingBlock = 'Add training block';
  static const editTrainingBlocks = 'Edit training blocks';
  static const trainingBlocksHint =
      'Organise your programme into focused blocks of consecutive weeks.';
  static const trainingBlockName = 'Block name';
  static const trainingBlockFocus = 'Training focus';
  static const trainingBlockLength = 'Length';
  static const blockTrainingDays = 'Training days (optional)';
  static const blockTrainingDaysHint =
      'Choose days to apply across this block, or leave this blank to plan each week separately. You can edit any week in Weekly Schedule.';
  static const removeBlockTrainingDay = 'Remove training day from block?';
  static String removeBlockTrainingDayMessage(String day) =>
      'This removes $day from every week in this block and clears any workouts assigned to that day.';
  static const trainingBlockProgression = 'Progression notes';
  static const trainingBlockProgressionHint =
      'Describe how you want to progress during this block.';
  static const trainingBlockManualHint =
      'Progression notes guide your training. Set workout targets in Define Workouts.';
  static const removeTrainingBlock = 'Remove training block';
  static const removeTrainingBlockMessage =
      'This removes the block and its weeks, including their workout assignments.';
  static const increaseBlockWeeks = 'Add a week to this block';
  static const decreaseBlockWeeks = 'Remove a week from this block';
  static const trainingBlocksRequired = 'Add at least one training block.';
  static const trainingBlockNameRequired = 'Give every training block a name.';
  static const trainingBlockWeeksInvalid =
      'Each block must have at least one week and together cover the programme.';
  static const blockFocusBase = 'Base';
  static const blockFocusAccumulation = 'Accumulation';
  static const blockFocusHypertrophy = 'Hypertrophy';
  static const blockFocusStrength = 'Strength';
  static const blockFocusPeak = 'Peak';
  static String trainingBlockNumber(int number) => 'Block $number';
  static String trainingBlockWeekRange(int first, int last) =>
      first == last ? 'Week $first' : 'Weeks $first–$last';
  static const reviewAndPublish = 'Review & Publish';
  static const programmeReviewIntro =
      'Verify your custom training structure before adding it to your library.';
  static const programmeArchitecture = 'Programme architecture';
  static const programmePublicationPreview = 'Publication preview';
  static const programmePublicationHint =
      'Publish to your personal library on this device. Your programme stays private and is available offline.';
  static const programmeVisibility = 'Visibility';
  static const programmePrivateLocal = 'Private (Local)';
  static const programmeDeloadWeeks = 'Deload weeks';
  static const programmeRpeTargets = 'RPE targets';
  static const programmeRpePrescribed = 'Prescribed';
  static const programmeRpeIncludesRirEstimates = 'Includes RIR estimates';
  static const programmeAverageEstimatedRpe = 'Intensity (avg estimated RPE)';
  static const programmeRirEstimateHint =
      'Uses RPE targets where set; otherwise estimates RPE as 10 − RIR, limited to 1–10.';
  static const programmeTargetsNotSet = 'Not set';
  static const programmeWeeklyWorkload = 'Weekly workload';
  static const programmeAverageRpe = 'Intensity (avg target RPE)';
  static const programmeAverageWorkingSets = 'Volume (working sets / week)';
  static const programmePhase = 'Phase';
  static const programmePhases = 'Phases';
  static const programmeFrequency = 'Frequency';
  static const programmeUnique = 'Unique';
  static const programmeReadyToPublish = 'Ready to publish';
  static const publish = 'Publish';
  static String programmeReviewPhase(String focus) => '$focus phase';
  static String programmeReviewPhaseName(int number, String name) =>
      'Phase $number: $name';
  static String programmeReviewFrequency(int min, int max) =>
      min == max ? '$max' : '$min–$max';
  static String programmeReviewMoreExercises(int count) => '+$count more';
  static String programmeReviewBusiestWeek(int sets) =>
      'Busiest week: $sets working ${sets == 1 ? 'set' : 'sets'}';
  static const nextReviewAndPublish = 'Next: Review & Publish';
  static const dragToReorder = 'Drag to reorder';
  static const selectExerciseToConfigure = 'Select an exercise to configure';
  static const noExercisesInWorkout = 'No exercises in this workout yet';
  static const addExercisesToGetStarted =
      'Add exercises to get started building your workout.';
  static const weightColumn = 'WEIGHT';
  static const restColumn = 'REST';
  static const durationColumn = 'DURATION';
  static const distanceColumn = 'DISTANCE';
  static String toggleSetTypeLabel(String setLabel, String nextType) =>
      'Change $setLabel to $nextType';
  static const durationUnit = 'min';
  static const durationInputHint = '05:00';
  static const configLabel = 'Configuration';
  static const reorderButton = 'Reorder';
  static const defaultRestHint = 'Default rest (seconds)';

  // V1-M4-008 — superset / execution groups
  static const supersets = 'Supersets';
  static const superset = 'Superset';
  static const addSuperset = 'Add superset';
  static String supersetBlockTitle(int number) => 'Superset Block $number';
  static const cancelSelection = 'Cancel Selection';
  static const createSuperset = 'Create superset';
  static const editSuperset = 'Edit superset';
  static const addToSuperset = 'Add to superset';
  static const removeFromSuperset = 'Remove from superset';
  static const deleteSuperset = 'Delete superset';
  static const supersetGroup = 'Superset group';
  static const groupedExercises = 'Grouped exercises';
  static const supersetChooseExercises = 'Choose exercises';
  static const supersetSelectionOrderHint =
      'Choose exercises in the order you want to perform them.';
  static String supersetSelectedCount(int count) => '$count selected';
  static String supersetOrderPosition(int order) => 'Order $order';
  static const supersetDeleteHint =
      'Deleting the group keeps its exercises in this workout.';
  static const noSuperset = 'No superset';
  static const executionOrder = 'Execution order';
  static const moveUpInSuperset = 'Move up in superset';
  static const moveDownInSuperset = 'Move down in superset';
  static const supersetCreated = 'Superset created.';
  static const supersetUpdated = 'Superset updated.';
  static const supersetRemoved = 'Superset removed.';
  static const supersetInvalidSelection =
      'Select at least two exercises to create a superset.';
  static const supersetCrossWorkoutInvalid =
      'Superset members must belong to the same workout.';
  static const supersetOrderLabel = 'Order';
  static const supersetRunnerHint =
      'Complete these exercises back-to-back before resting.';
  static const supersetHistoryLabel = 'Superset';

  static const workoutRestLabel = 'Rest between exercises';
  static const workoutRestHint = 'Default rest (seconds)';
  static const restSecondsUnit = 's';
  static const weekTypeLabel = 'Week type';

  // V1-M4-008b — slot day assignment
  static const scheduledDayRequired =
      'Select a day for each workout when planning more than 7 per week.';
  static const programmeGoalsRequired =
      'Select at least one goal for your programme.';

  // Workout builder — validation
  static const workoutNameRequired = 'Workout name is required.';
  static const addAtLeastOneExercise = 'Add at least one exercise.';
  static const addAtLeastOneSet = 'Add at least one set.';
  static const minRepsAtLeast1 = 'Min reps must be at least 1.';
  static const maxRepsAtLeast1 = 'Max reps must be at least 1.';
  static const repsAtLeast1 = 'Reps must be at least 1.';
  static const enterValidWeight = 'Enter a valid weight.';
  static const rpeMinBetween1And10 = 'RPE min must be between 1 and 10.';
  static const rpeMaxBetween1And10 = 'RPE max must be between 1 and 10.';
  static const rpeMinCannotExceedMax = 'RPE min cannot exceed RPE max.';
  static const rirCannotBeNegative = 'RIR cannot be negative.';
  static const restCannotBeNegative = 'Rest cannot be negative.';

  // Workout builder — exercise card
  static String exerciseNumberLabel(int number) => 'Exercise #$number';
  static String setNumberLabel(int number) => 'Set $number';

  // Exercise dataset sync
  static const checkingForUpdates = 'Checking for updates...';
  static const downloadingUpdate = 'Downloading...';
  static const importingExercises = 'Importing exercises...';
  static const exerciseLibraryLoadIncluded = 'Load exercises';
  static const exerciseLibraryIncludedHint =
      'Load the exercises included with the app. No internet connection is needed.';

  // Programme builder presentation
  static const programmeCreateTitle = 'New Programme';
  static const saveDraft = 'Save Draft';
  static const programmeDraft = 'Draft';
  static const programmeDrafts = 'Drafts';
  static const programmeDraftSaved = 'Programme draft saved.';
  static const programmeWorkoutScope = 'Workout scope';
  static const programmeCustomDay = 'Custom for this day';
  static const programmeRepeatInBlock = 'Repeat in this block';
  static const programmeRepeatCopiesHint =
      'Repeat on the same weekday throughout this block. Each copy can be edited separately; later changes apply only to the day being edited.';
  static String programmeRepeatWorkoutConfirm(String day, String block) =>
      'Copy this workout to every $day in $block? Missing training days will be added and existing workouts on that weekday will be replaced. Other days and blocks stay as they are.';
  static const primaryGoal = 'Primary Goal';
  static const hypertrophyGoal = 'Hypertrophy';
  static const strengthGoal = 'Strength';
  static const enduranceGoal = 'Endurance';
  static const moreGoals = 'More goals';
  static const selectProgrammeDuration = 'Select duration';
  static String programmeDurationWeeks(int count) =>
      '$count ${count == 1 ? 'week' : 'weeks'}';
  static const shortenProgramme = 'Shorten programme?';
  static const shortenProgrammeMessage =
      'Workouts in the removed weeks will be removed from this draft.';
  static const typicalTrainingWeek =
      'Select your preferred training days for a typical week.';
  static const typicalWeekChangesHint = 'Changes here apply to every week.';
  static const buildWeeklyWorkouts = 'Build Weekly Workouts';
  static const planYourWeek = 'Plan your week';
  static const planYourWeekHint =
      'Select which days you’ll be training and assign workout templates to them.';
  static String programmeBuilderStep(int step) => 'Step $step of 5';
  static const nextDefineWorkouts = 'Next: Define Workouts';
  static const assignWorkoutTemplate = 'Assign Workout Template';
  static const selectWorkoutTemplate = 'Select a workout…';
  static const programmeRestDay = 'Rest Day';
  static const programmeTrainingDay = 'Training day';
  static String trainingWithWorkout(String name) => 'Training: $name';
  static const progressionLogic = 'Progression Logic';
  static const manualProgression = 'You control your progression';
  static const manualProgressionHint =
      'Adjust loads and plan deload weeks as you review your training.';
  static const buildScienceBackedResults = 'Build Science-Backed Results';
  static const programmePlanningHint =
      'Plan your weeks, choose your workouts, and build a routine you can follow.';
  static const plannedWeeks = 'Planned weeks';
  static String programmePreparation(int assigned, int total) =>
      '$assigned of $total workouts assigned';
  static const reviewProgrammeHint =
      'Review your weeks and workouts before saving locally.';
  static const defineWorkouts = 'Define Workouts';
  static const programmeWorkoutTemplatesHint =
      'Choose a scheduled day to create or assign a workout template.';
  static String programmeWeekLabel(int week) => '$weekLabelPrefix $week';
  static String programmeWeekNeedsWorkoutDay(int week) =>
      'Select at least one workout day for Week $week.';
  static String programmeDayNeedsWorkout(int week, String day) =>
      'Assign a workout to $day in Week $week.';
  static const programmeDayWorkoutsHint =
      'Choose a workout day to edit its exercises and targets.';
  static String programmeDayTemplate(String day, String template) =>
      '$day · $template';
  static const manageTrainingWeeks = 'Manage weeks and assignments';
  static const moveExerciseUp = 'Move exercise up';
  static const moveExerciseDown = 'Move exercise down';
  static String programmeExerciseCount(int count) => 'Exercises ($count)';
  static String programmeSetCount(int count) =>
      count == 1 ? '1 set' : '$count sets';
  static String programmeWorkoutSlot(int week, String day) =>
      'Week $week · $day';
  static const defineWorkoutsHint =
      'Build your training weeks, assign workouts, and choose deload weeks.';

  // Programme builder
  static const programmeBuilder = 'Programme Builder';
  static const createProgramme = 'Create programme';
  static const editProgramme = 'Edit programme';
  static const programmeName = 'Programme name';
  static const programmeNameHint = 'e.g. Summer Strength';
  static const addWeek = 'Add week';
  static const removeWeek = 'Remove week';
  static const duplicateWeek = 'Duplicate week';
  static const addWorkoutSlot = 'Add workout';
  static const workoutOptions = 'Workout options';
  static String programmeWorkoutCount(int count) =>
      count == 1 ? '1 Workout' : '$count Workouts';
  static const editExercise = 'Edit exercise';
  static String workoutExerciseTotal(int count) =>
      count == 1 ? '1 Exercise' : '$count Exercises';
  static String workoutDurationEstimate(int minutes) =>
      'Estimated $minutes mins';
  static String exerciseRepsSummary(String reps) => '$reps Reps';
  static String exerciseRestSummary(int seconds) => '${seconds}s Rest';
  static String exerciseRpeSummary(String rpe) => 'RPE $rpe';
  static const removeSlot = 'Remove workout';
  static String removeWorkoutDay(String day) => 'Remove $day workout';
  static const assignTemplate = 'Assign workout';
  static const assignWorkoutHint =
      'Create a workout or reuse one you already have.';
  static const saveProgramme = 'Save programme';
  static const discardProgrammeChanges = 'Discard changes';
  static const unsavedProgrammeChanges = 'Unsaved changes';
  static const unsavedProgrammeChangesMessage =
      'Discard your changes and leave this programme?';
  static const noWeeksAdded = 'No weeks added yet.';
  static const noWeeksAddedHint =
      'Add at least one week to build your programme.';
  static const weekLabelPrefix = 'Week';
  static const programmeSaved = 'Programme saved.';
  static const programmeSaveFailed = 'Could not save the programme.';
  static const programmeLoadFailed = 'Could not load the programme.';
  static const programmeInvalid =
      'Please fix the highlighted programme fields.';
  static const weekNameRequired = 'Week name is required.';
  static const programmeNameRequired = 'Programme name is required.';
  static const addAtLeastOneWeek = 'Add at least one week.';
  static const addAtLeastOneSlot = 'Add at least one workout slot per week.';
  static const addAtLeastOneTemplate = 'Add at least one workout template.';
  static const selectTemplateForSlot = 'Select a workout for this slot.';
  static const weekSequenceMismatch = 'Week numbers must be sequential.';
  static const activeProgrammeWarning =
      'This programme is currently active. Changing weeks or workouts may affect ongoing sessions.';
  static const programmeDetailsSectionTitle = 'Programme Details';
  static const programmeWeeksSectionTitle = 'Weeks';
  static const programmeWorkoutSlotsTitle = 'Workouts';
  static const weekTemplateEmpty = 'No template assigned';
  static const slotDayLabel = 'Day';
  static const noProgrammesYet = 'No programmes yet.';
  static const noProgrammesYetHint =
      'Create your first programme to start tracking your training plan.';
  static const loadingProgrammes = 'Loading programmes...';
  static const programmesLoadFailed = 'Could not load programmes.';
  static const duplicateProgramme = 'Duplicate programme';
  static const archiveProgramme = 'Archive programme';
  static const deleteProgramme = 'Delete programme';
  static const activateProgramme = 'Activate programme';
  static const deactivateProgramme = 'Deactivate programme';
  static const programmeActive = 'Active';
  static const programmeInactive = 'Inactive';
  static const programmeActivated = 'Programme activated.';
  static const programmeDeactivated = 'Programme deactivated.';
  static const programmeArchived = 'Archived';
  static const newProgramme = 'New';
  static const aiGenerated = 'AI-Generated';
  static const custom = 'Custom';
  static const imported = 'Imported';
  static const completed = 'Completed';
  static const replaced = 'Replaced';
  static const weeks = 'Weeks';
  static const daysPerWeek = 'Days/Wk';
  static const goal = 'Goal';
  static const importAedifyPlan = 'Import .aedifyplan or file';
  static const allFilter = 'All';
  static const noWorkoutTemplatesAvailable = 'No workout templates available.';
  static const dayTypeLabel = 'Day type';
  static const optionalDescription = 'Optional description';
  static const addWeekContent = 'Add a new week to your programme.';
  static const createTemplate = 'Create template';
  static const saveTemplate = 'Save template';
  static const programmeTemplateBuilderHint =
      'Build a workout for this programme. It will be saved with your programme.';
  static const templateName = 'Template name';
  static const templateNameHint = 'e.g. Upper Body A';
  static const selectExercisesForTemplate = 'Add exercises';
  static const noSavedWorkoutsToImport = 'No saved workouts to import.';
  static const fromSavedWorkouts = 'From saved workouts';
  static const programmeTemplates = 'Programme templates';
  static const templateCreated = 'Template created.';

  // Workout runner
  static const workoutInProgress = 'Workout in progress';
  static const discardWorkout = 'Discard';
  static const resumeWorkout = 'Resume workout';
  static const startWorkout = 'Start workout';
  static const completeWorkout = 'Complete workout';
  static const cancelWorkout = 'Cancel workout';
  static const cancelWorkoutMessage =
      'Cancel this workout? No completed workout will be created.';
  static const recoverWorkout = 'Recover workout';
  static const recoverWorkoutMessage =
      'A workout was still in progress. Resume where you left off?';
  static const workoutRecovered = 'Workout recovered.';
  static const workoutCompleted = 'Workout completed.';
  static const workoutCancelled = 'Workout cancelled.';
  static const workoutRunnerLoadFailed = 'Could not load the workout session.';
  static const workoutRunnerSaveFailed = 'Could not save workout progress.';
  static const workoutRunnerCompleteFailed = 'Could not complete the workout.';
  static const workoutRunnerAbandonFailed =
      'Could not discard the workout session.';
  static const noActiveWorkout = 'No active workout.';
  static const noSetsYet = 'No sets yet.';
  static const markCompleted = 'Mark completed';
  static const markSkipped = 'Mark skipped';
  static const sessionNotes = 'Session notes';
  static const setNotes = 'Set notes';
  static const actualReps = 'Actual reps';
  static const actualWeight = 'Actual weight';
  static const actualRpe = 'Actual RPE';
  static const actualRir = 'Actual RIR';
  static const actualDuration = 'Actual duration';
  static const actualDistance = 'Actual distance';
  static const pauseWorkout = 'Pause workout';
  static const continueWorkout = 'Continue workout';
  static const inProgressWorkout = 'Workout in progress';
  static const setCompleted = 'Set completed';
  static const workoutInterrupted = 'Workout interrupted';
  static const workoutInterruptedMessage =
      'Your progress is safe. Resume when you are ready.';
  static const finishWorkoutSummary = 'Finish workout';
  static const finishWorkoutSummaryMessage =
      'Review your session details before completing.';
  static const duration = 'Duration';
  static const totalVolume = 'Total volume';
  static const setsCompleted = 'Sets';
  static const exercisesCompleted = 'Exercises';
  static const weightLabel = 'Weight';
  static const repsLabel = 'Reps';

  static const byokProviderOpenAiDescription =
      'Widely used, strong general-purpose models with broad tooling support.';
  static const byokProviderAnthropicDescription =
      'Best-in-class reasoning and safety, excellent for complex workout analysis.';
  static const byokProviderGoogleDescription =
      'Fast, capable models with very large context windows and competitive pricing.';

  // V1-M4-005 — history & library
  static const savedWorkouts = 'Saved Workouts';
  static const workoutHistory = 'Workout History';
  static const completedWorkouts = 'Completed workouts';
  static const noSavedWorkoutsYet = 'No saved workouts yet.';
  static const noSavedWorkoutsYetHint =
      'Create a workout template to reuse it later.';
  static const noWorkoutHistoryYet = 'No workout history yet.';
  static const noWorkoutHistoryYetHint =
      'Completed workouts will appear here after you finish a session.';
  static const savedWorkoutArchived = 'Workout archived.';
  static const workoutDeleted = 'Workout deleted.';
  static const programmeDeleted = 'Programme deleted.';
  static const archiveWorkout = 'Archive workout';
  static const deleteWorkout = 'Delete workout';
  static const workoutLibraryLoadFailed = 'Could not load saved workouts.';
  static const workoutHistoryLoadFailed = 'Could not load workout history.';
  static const workoutHistoryDetailLoadFailed =
      'Could not load workout details.';
  static const sourceSavedWorkout = 'Saved workout';
  static const sourceProgramme = 'Programme';
  static const sourceStandalone = 'Standalone';
  static const completedOn = 'Completed on';
  static const sessionDuration = 'Duration';
  static const sessionSource = 'Source';
  static const workoutHistoryDetails = 'Workout details';
  static const archiveSavedWorkoutConfirm = 'Archive this workout?';
  static const deleteSavedWorkoutConfirm =
      'Delete this workout? Completed workout history must be preserved.';
  static const archiveProgrammeConfirm = 'Archive this programme?';
  static const deleteProgrammeConfirm =
      'Delete this programme? Completed workout history must be preserved.';
  static const historyExerciseList = 'Exercises';
  static const historySetList = 'Sets';
  static const planned = 'Planned';
  static const actual = 'Actual';
  static const missingSession = 'Workout session not found.';

  // V1-M4-006 — custom exercise editor
  static const customExercise = 'Custom exercise';
  static const customExercises = 'Custom exercises';
  static const createCustomExercise = 'Create custom exercise';
  static const editCustomExercise = 'Edit custom exercise';
  static const customExerciseEditorHint =
      'Make it yours. Define the movement, then choose how to track it.';
  static const customExerciseEditHint =
      'Refine the details you use each time you train.';
  static const customExerciseSetup = 'Training setup';
  static const customExerciseMuscleGroupsHint =
      'Choose one or more areas this exercise trains.';
  static const customExerciseNameAndMusclesRequired =
      'An exercise name and muscle group are required.';
  static const customExerciseName = 'Exercise name';
  static const customExerciseNameHint = 'Single-arm landmine press';
  static const customExerciseSaved = 'Custom exercise saved.';
  static const customExerciseDeleted = 'Custom exercise deleted.';
  static const customExerciseSaveFailed = 'Could not save the custom exercise.';
  static const customExerciseLoadFailed = 'Could not load the custom exercise.';
  static const customExerciseDeleteFailed =
      'Could not delete the custom exercise.';
  static const customExerciseDeleteConfirm =
      'Delete this custom exercise? Existing history must remain understandable.';
  static const customExerciseMissingFields =
      'Please complete the required custom exercise fields.';
  static const customExerciseMuscleGroups = 'Muscle groups';
  static const customExerciseModality = 'Modality';
  static const customExerciseEquipment = 'Equipment';
  static const customExerciseDifficulty = 'Difficulty';
  static const customExerciseSteps = 'Instructions';
  static const customExerciseAddStep = 'Add instruction';
  static const customExerciseNoSteps = 'No instructions added.';
  static const customExerciseUseInWorkout = 'Use in workout';
  static const customExerciseUseInProgramme = 'Use in programme';
  static const noCustomExercisesYet = 'No custom exercises yet.';
  static const noCustomExercisesYetHint =
      'Create a custom exercise when the built-in library does not match your setup.';
  static const customExerciseUnsavedChanges = 'Unsaved changes';
  static const customExerciseUnsavedChangesMessage =
      'Discard your changes and leave this custom exercise?';
  static const customExerciseDelete = 'Delete exercise';
  static const customExerciseDiscard = 'Discard';
  static const customExerciseRemoveStep = 'Remove step';
  static const customExerciseLoggingType = 'Tracking';
  static const customExerciseLoggingTypeDesc =
      'How would you like to track this exercise?';
  static const customExerciseLoggingTypeRepsOnly = 'Reps only';
  static const customExerciseLoggingTypeRepsOnlyDesc = 'Simple volume tracking';
  static const customExerciseLoggingTypeWeightReps = 'Weight & reps';
  static const customExerciseLoggingTypeWeightRepsDesc =
      'Standard strength tracking';
  static const customExerciseLoggingTypeDuration = 'Duration';
  static const customExerciseLoggingTypeDurationDesc = 'Time-based tracking';
  static const createExercise = 'Create exercise';
  static const customExercisePrimaryMuscleGroup = 'Primary Muscle Group';
  static const customExerciseInstructionsHint =
      'Describe the movement, cues, and safety tips...';
  static const customExerciseInstructionsOptional = 'Optional';
  static const customExerciseAddCueList = 'Add cue list';
  static const customExerciseUseText = 'Use free text';
  static const customExerciseNameLabel = 'Exercise name';
  static const customExerciseNameHintPlaceholder = 'e.g., Cable Face Pulls';
  static const customExerciseEquipmentSelect = 'Select equipment';
  static const customExerciseInstructionsLabel = 'Instructions & form notes';
  static const customExerciseStepHint =
      'e.g., Stand with feet shoulder-width apart';

  // Programme calendar
  static const programmeCalendar = 'Programme Calendar';
  static const programmeProgress = 'Programme progress';
  static const programmeScheduleHint = 'Your training, one week at a time.';
  static const programmeCurrentWeek = 'Current week';
  static const programmeEmptyScheduleHint =
      'Edit your programme to add weeks and schedule your workouts.';
  static String programmeWorkoutCompletion(int completed, int total) =>
      '$completed of $total workouts completed';
  static const activeRecovery = 'Active Recovery';
  static const currentPhase = 'Current Phase';
  static const weekDeload = 'Deload';
  static const noWorkoutsInWeek = 'No workouts this week';
  static const workoutDetail = 'Workout Details';
  static const workoutDetailLoadError = 'Could not load workout details.';
  static const programmeCalendarLoadFailed =
      'Could not load programme details.';
  static const edit = 'Edit';
  static const todaysWorkout = "Today\u0027s Workout";
  static const today = 'Today';
  static const noWorkoutToday = 'No workout scheduled today';
  static const noWorkoutTodayMessage =
      'Use today to recover and come back ready for your next session.';
  static const startTodaysWorkout = "Start Today\u0027s Workout";

  // Workout runner
  static const sessionInProgress = 'Session in Progress';
  static const resumeSessionSubtitle =
      'You have an active workout session. Would you like to continue where you left off or start fresh?';
  static const inProgressLabel = 'In Progress';
  static const timeElapsed = 'Time Elapsed';
  static String timeElapsedLabel(String value) => '$timeElapsed: $value';
  static const currentExercise = 'Current Exercise';
  static const abandonWorkout = 'Abandon Workout';
  static const exitWorkout = 'Exit workout';
  static const progressLabel = 'Progress';
  static const finishEarly = 'Finish Early';
  static const finish = 'Finish';
  static const logSet = 'Log Set';
  static const runnerTrainingLog = 'Training log';
  static const runnerLive = 'LIVE';
  static const runnerActiveSet = 'Current set';
  static const runnerUndoSet = 'Undo completion';
  static const runnerRestoreSet = 'Restore set';
  static const skipRest = 'Skip rest';
  static String runnerRound(int number, String type) => '$type round $number';
  static String runnerSetProgress(int completed, int total) =>
      '$completed of $total sets logged';
  static String runnerSkippedSets(int count) => '$count skipped';
  static String runnerExerciseFraction(int completed, int total) =>
      '$completed of $total';
  static String runnerExerciseTotal(int total) => 'of $total';
  static String runnerProgressPercent(int percent) =>
      '$percent% $progressLabel';
  static String logSetWithLabel(String label, String exerciseName) =>
      'Log $label ($exerciseName)';
  static String targetRepsLabel(String reps) => 'Target: $reps Reps';
  static const restTime = 'Rest Time';
  static String restTimeRemaining(String value) => '$value remaining';
  static const skipRestAndLogNextSet = 'Skip Rest & Log Next Set';
  static const addNote = 'Add note';
  static const saveNote = 'Save note';
  static const formGuidance = 'Form Guidance';
  static const upNext = 'Up next';
  static const previousColumn = 'PREV';
  static const logColumn = 'LOG';
  static const kilogramsAbbreviation = 'KG';
  static const warmupSetPrefix = 'W';
  static const workingSetPrefix = 'S';
  static const unavailableValue = '\u2014';
  static const insightForProgress = 'Insight for Progress';
  static const insightPlaceholder =
      'Personalized training insights are coming in M5. Your workout can still be logged fully offline today.';
  static const exerciseGuide = 'Exercise Guide';
  static const muscleFocus = 'Muscle Focus';
  static const executionSteps = 'Execution Steps';
  static const substitute = 'Substitute';
  static const previous = 'Previous';
  static const weightKg = 'Weight (kg)';

  // Exercise detail
  static const exerciseVideoPreview = 'Video preview';
  static const exercisePreviousVideo = 'Previous video';
  static const exerciseNextVideo = 'Next video';
  static String exerciseVideoPosition(int current, int total) =>
      '$current of $total';
  static const exerciseInstructionsAudioHint =
      'Listen to any step as you train.';
  static const avoidExercise = 'Avoid this exercise';
  static const allowExercise = 'Allow this exercise';
  static const exerciseAvoidedHint = 'This exercise is on your avoid list.';
  static const close = 'Close';
  static const guidance = 'Guidance';
  static const performance = 'Performance';
  static const musclesWorked = 'Muscles Worked';
  static const primary = 'Primary';
  static const secondary = 'Secondary';
  static String exerciseStepLabel(int stepNumber) => 'Step $stepNumber';
  static const typeYourNotesHere = 'Type your notes here';
  static const exerciseNotesComingSoon =
      'Personal exercise notes are coming soon.';
  static const noHistoryYet = 'No History Yet';
  static const noHistoryHint =
      'Complete this exercise in a workout to start tracking your performance metrics.';
  static const askAiCoach = 'Ask AI Coach';

  // Missing equipment labels
  static const onboardingEquipmentMachine = 'Machine';
  static const onboardingEquipmentEzBar = 'EZ bar';
  static const onboardingEquipmentBosuBall = 'Bosu ball';
  static const onboardingEquipmentMedicineBall = 'Medicine ball';
  static const onboardingEquipmentPlate = 'Plate';
  static const onboardingEquipmentTrx = 'TRX';
  static const onboardingEquipmentVitruvian = 'Vitruvian';
  static const onboardingEquipmentOther = 'Other';

  // BYOK provider and model display names
  static const byokProviderNameOpenAi = 'OpenAI';
  static const byokModelGpt4o = 'GPT-4o';
  static const byokModelGpt4oMini = 'GPT-4o mini';
  static const byokModelO1 = 'o1';
  static const byokModelO1Mini = 'o1-mini';
  static const byokProviderNameAnthropic = 'Anthropic';
  static const byokModelClaudeSonnet46 = 'Claude Sonnet 4.6';
  static const byokModelClaudeHaiku45 = 'Claude Haiku 4.5';
  static const byokModelClaudeOpus47 = 'Claude Opus 4.7';
  static const byokProviderNameGoogle = 'Google';
  static const byokModelGemini25Pro = 'Gemini 2.5 Pro';
  static const byokModelGemini25Flash = 'Gemini 2.5 Flash';

  // Custom exercise validation
  static const customExerciseNameRequired = 'Name is required.';
  static const customExerciseMuscleGroupRequired =
      'At least one muscle group is required.';
  static String customExerciseStepEmpty(int step) =>
      'Step $step cannot be empty.';

  // Rest timer
  static const restMinus15 = '-15s';
  static const restPlus15 = '+15s';

  // Duration abbreviations
  static const durationHoursAbbreviation = 'h';
  static const durationMinutesAbbreviation = 'm';
  static const secondsUnitAbbreviation = 's';

  // Workout builder — exercise filter & picker
  static const filterAll = 'All';
  static const filterChest = 'Chest';
  static const filterBack = 'Back';
  static const filterLegs = 'Legs';
  static const filterShoulders = 'Shoulders';
  static const filterArms = 'Arms';
  static const filterCore = 'Core';
  static const filterTriceps = 'Triceps';
  static const filterBiceps = 'Biceps';
  static const filterQuads = 'Quads';
  static const filterHamstrings = 'Hamstrings';
  static const filterGlutes = 'Glutes';
  static const filterMultiSelectEnabled = 'Multi-select enabled';
  static const filterRefineLibrary = 'Refine Library';
  static const filterClearAll = 'Clear All';
  static const filterApply = 'Apply Filters';
  static const filterCancel = 'Cancel';
  static String filterConfirmSelection(int count) =>
      'Confirm Selection ($count)';
  static const filterDumbbell = 'Dumbbell';
  static const filterBarbell = 'Barbell';
  static const filterMachine = 'Machine';
  static const filterBodyweight = 'Bodyweight';
  static const filterStrength = 'Strength';
  static const filterFlexibility = 'Flexibility';
  static const filterCardio = 'Cardio';
  static const filterNovice = 'Novice';
  static const filterBeginner = 'Beginner';
  static const filterIntermediate = 'Intermediate';
  static const filterExpert = 'Expert';
  static const filterNoviceDesc = 'Just getting started';
  static const filterBeginnerDesc = 'Focus on form and safety';
  static const filterIntermediateDesc = 'Increased intensity and complexity';
  static const filterExpertDesc = 'High-skill movements';

  // Workout builder — set table
  static const rpeHint = 'RPE 8-9';

  // Programme workout detail
  static const workoutViewSets = 'View sets';
  static const workoutHideSets = 'Hide sets';
  static const workoutVariableTargets = 'Targets vary by set';
  static const workoutFlowHint =
      'Review your exercises and targets before you begin.';
  static const workoutTotalSets = 'Total sets';
  static const workoutEstimatedDuration = 'Est. duration';
  static String workoutWorkingSets(int count) =>
      '$count working ${count == 1 ? 'set' : 'sets'}';
  static String workoutWarmupSets(int count) =>
      '$count warm-up ${count == 1 ? 'set' : 'sets'}';
  static String workoutSetDetailsLabel(int number, String type) =>
      'Set $number · $type';
  static const workoutFlow = 'Workout Flow';
  static const movements = 'Movements';
  static const minutes = 'Minutes';
  static const focusLabel = 'Focus';
  static const setsAndReps = 'Sets x Reps';
  static const setsAndDuration = 'Sets x Duration';
  static const intensity = 'Intensity';
  static const readyToPush = 'Ready to push?';
  static const sessionInspirationMessage =
      'This session is designed for peak performance. Ensure you have proper hydration and your equipment is set up before starting.';

  // Session complete screen
  static const sessionComplete = 'Session Complete';
  static const workoutSummary = 'Workout Summary';
  static const aedifyInsight = 'Aedify Insight';
  static const backToHome = 'Back to Home';
  static const shareSummary = 'Share Summary';
  static const setsLabel = 'Sets';
  static const volumeLabel = 'Volume';
  static String recoveryIsProgress(int percentage) =>
      'Recovery is progress. You completed $percentage% of your planned volume today. Your schedule will stay on track for the next session.';
  static const nextSessionInfo = 'Next chest focus: Monday, 8:00 AM';
  static const completionInsight =
      'Exceptional session! You completed all your planned work. Recovery is progress — your body adapts and grows between sessions.';

  // Finish early dialog
  static const finishWorkoutEarly = 'Finish Workout Early?';
  static const finishEarlyMessage =
      'You still have {remaining} exercises remaining in this session. Your progress so far will be saved to your history.';
  static const finishEarlyReason = 'Why are you finishing?';
  static const finishEarlyReasonOutOfTime = 'Out of time';
  static const finishEarlyReasonInjuryPain = 'Injury/Pain';
  static const finishEarlyReasonEquipmentIssue = 'Equipment Issue';
  static const finishEarlyReasonTooTired = 'Too Tired';
  static const finishAndSaveSession = 'Finish & Save Session';

  // Exit workout sheet
  static const exitWorkoutTitle = 'Exit Workout?';
  static const exitWorkoutMessage =
      'Are you sure you want to end your session? Your current progress is saved below.';
  static const currentSession = 'Current Session';
  static const exercisesComplete = 'Exercises Complete';
  static const finishAndSave = 'Finish & Save';
  static const abandonSession = 'Abandon Session';
  static const savedWorkoutsHistoryNote =
      'Saved workouts can be viewed in your';
  static const historyTab = 'History';
  static const historyTabSuffix = 'tab.';
}
