/// User-facing copy for the onboarding flow (design v2).
///
/// Strings that already exist in `AppStrings` (Continue, Skip for now, goal
/// and limitation labels, unit labels, …) are reused from there.
class OnboardingStrings {
  OnboardingStrings._();

  // Welcome.
  static const welcomeLineOne = 'Build yourself.';
  static const welcomeLineTwo = 'Privately.';
  static const welcomeBody =
      'Your training profile stays local while Aedify shapes plans around '
      'your schedule, constraints, and goals.';
  static const localFirstTitle = 'Local-first protocol';
  static const localFirstOnDevice =
      'Training profile and edits stay on-device.';
  static const localFirstAiOptional =
      'AI remains optional and bring-your-own-key.';
  static const localFirstEditable = 'Every choice stays editable after setup.';
  static const intelligenceTitle = 'Intelligence layer';
  static const intelligenceBody =
      'Optionally connect your own AI provider later for planning help. '
      'No telemetry, full local control.';
  static const getStarted = 'Get started';
  static const welcomeFooter =
      'Takes about 3 minutes. Every choice stays editable.';

  // Progress.
  static String stepCount(int step, int total) => '$step / $total';
  static String stepSemantics(int step, int total) => 'Step $step of $total';

  // 1 · Personal details.
  static const detailsTitle = 'Personal details';
  static const detailsSubtitle =
      'Your name is required. The rest is optional, but helps with load and '
      'progression suggestions.';
  static const displayNameRequired = 'Enter your name to continue.';
  static const displayNameHint = 'What should we call you?';
  static const dateOfBirthHint = 'DD / MM / YYYY';
  static const sex = 'Sex';
  static const preferredUnits = 'Preferred units';
  static const metricChoice = 'Metric · kg, cm';
  static const imperialChoice = 'Imperial · lbs, in';

  // 2 · Goals.
  static const goalsTitle = 'Your goals';
  static const goalsSubtitle =
      'What are your main fitness goals? Pick any. Your plan and tips adapt '
      'to them.';
  static const goalBuildMuscleHint = 'Hypertrophy-led volume';
  static const goalStrengthHint = 'Heavier top sets, lower reps';
  static const goalLoseWeightHint = 'Keep muscle while you cut';
  static const goalEnduranceHint = 'More work in less rest';
  static const goalGeneralHint = 'Balanced, sustainable training';
  static const goalFlexibilityHint = 'Mobility and range of motion';

  // 3 · Experience.
  static const experienceTitle = 'Your training experience';
  static const experienceSubtitle =
      'How long have you been training? This tunes progression, exercise '
      'complexity and recovery.';
  static const beginner = 'Beginner (0–6 mo)';
  static const beginnerHint =
      'Learning movement patterns and building consistency.';
  static const intermediate = 'Intermediate (6 mo–2 yr)';
  static const intermediateHint =
      'Comfortable with structured progression and weekly training rhythm.';
  static const advanced = 'Advanced (2+ yr)';
  static const advancedHint =
      'Experienced with higher workloads, technique work, and periodized '
      'plans.';
  static const beginnerShort = 'Beginner';
  static const intermediateShort = 'Intermediate';
  static const advancedShort = 'Advanced';

  // 4 · Schedule.
  static const scheduleTitle = 'Your schedule';
  static const scheduleSubtitle =
      'Set a weekly rhythm that feels realistic so the plan fits your actual '
      'life.';
  static const trainingDays = 'Training days';
  static String dayCount(int days) => days == 1 ? '1 day' : '$days days';
  static const sessionLength = 'Session length';
  static const sessionLengthHint =
      'Use a quick pick or enter a custom duration.';
  static String minutesShort(int minutes) => '${minutes}m';
  static const custom = 'Custom';
  static const customHint = '45';
  static const minutes = 'min';
  static const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  // 5 · Equipment.
  static const equipmentTitle = 'Where do you train?';
  static const equipmentSubtitle =
      'Start from a setup, then tap to fine-tune. We only suggest exercises '
      'you can actually do.';
  static const quickSetups = 'Quick setups';
  static const fullGym = 'Full gym';
  static const fullGymHint = 'Everything a commercial gym has';
  static const homeGym = 'Home gym';
  static const homeGymHint = 'Rack, bar, bench and dumbbells';
  static const minimal = 'Minimal';
  static const minimalHint = 'Bodyweight, bands, a kettlebell';
  static const yourEquipment = 'Your equipment';
  static String equipmentCount(int selected, int total) =>
      '$selected of $total';
  static String selectedCount(int selected) => '$selected selected';
  static const customSetup = 'Custom setup';
  static const noEquipment = 'Bodyweight only';
  static const equipmentNote =
      'You can change your equipment any time in Profile.';
  static const barbell = 'Barbell';
  static const dumbbells = 'Dumbbells';
  static const bench = 'Bench';
  static const squatRack = 'Squat rack';
  static const pullUpBar = 'Pull-up bar';
  static const cable = 'Cable';
  static const machines = 'Machines';
  static const smith = 'Smith';
  static const ezBar = 'EZ bar';
  static const kettlebell = 'Kettlebell';
  static const bands = 'Bands';
  static const medBall = 'Med ball';
  static const cardio = 'Cardio';
  static const trx = 'TRX';
  static const bosu = 'Bosu ball';

  // 6 · Limitations.
  static const limitsTitle = 'Limitations and preferences';
  static const limitsSubtitle =
      'Flag anything we should protect, avoid, or work around.';
  static const areasToProtect = 'Areas to protect';
  static const exercisesToAvoid = 'Exercises to avoid';
  static const addExercise = '+ Add exercise';
  static const otherNotes = 'Other notes';
  static const otherNotesHint = 'e.g. Left knee is sensitive to deep lunges';
  static const exerciseLoading = 'Loading…';
  static String removeExercise(String name) => 'Remove $name';
  static String moreExercises(int count) => '+$count more';

  // 7 · Max lifts.
  static const maxLiftsTitle = 'Max lifts';
  static const optional = '(optional)';
  static const maxLiftsSubtitle =
      'Known 1RMs give weight suggestions a head start. They show as your '
      'starting strength in Stats.';
  static const bench1Rm = 'Bench press 1RM';
  static const benchExercise = 'Barbell bench press';
  static const squat1Rm = 'Squat 1RM';
  static const squatExercise = 'Barbell squat';
  static const deadlift1Rm = 'Deadlift 1RM';
  static const deadliftExercise = 'Barbell deadlift';
  static const liftPlaceholder = '—';
  static const maxLiftsNote =
      'Records and plateau checks still use only the sets you log.';
  static const dontKnowLifts = "I don't know mine yet";

  // 8 · AI setup.
  static const aiTitle = 'AI setup';
  static const aiSubtitle =
      'Aedify works fully without AI. You can add a provider key later in '
      'Settings.';
  static const aiOptionalTitle = 'AI is optional';
  static const aiOptionalBody =
      'Core Aedify features remain fully functional without AI connectivity.';
  static const aiKeyTitle = 'Bring your own key';
  static const aiKeyBody =
      'You control provider costs and model usage through your own API key.';
  static const aiPrivateTitle = 'Private by default';
  static const aiPrivateBody =
      'Your training data stays on this device unless you choose to send '
      'context to your provider.';
  static const skipAi = 'Skip AI for now';
  static const addApiKey = 'Add an API key';
  static const hideKeyForm = 'Hide key form';

  // 9 · Review.
  static const reviewTitle = 'Review your setup';
  static const reviewSubtitle = 'Tap any section to edit before you finish.';
  static const reviewPersonal = 'Personal details';
  static const reviewTrainingProfile = 'Training profile';
  static const reviewPlan = 'Plan parameters';
  static const reviewConstraints = 'Constraints and notes';
  static const reviewIntelligence = 'Intelligence layer';
  static const name = 'Name';
  static const units = 'Units';
  static const body = 'Body';
  static const goals = 'Goals';
  static const experience = 'Experience';
  static const scheduleRow = 'Schedule';
  static const equipmentRow = 'Equipment';
  static const maxLiftsRow = 'Max lifts';
  static const benchShort = 'Bench';
  static const squatShort = 'Squat';
  static const deadliftShort = 'Deadlift';
  static const protect = 'Protect';
  static const avoid = 'Avoid';
  static const favourites = 'Favourites';
  static const notes = 'Notes';
  static const notesAdded = 'Added';
  static const aiProvider = 'AI provider';
  static const notConfigured = 'Not configured';
  static const configured = 'Configured';
  static const notSet = 'Not set';
  static const none = 'None';
  static String editSection(String section) => 'Edit $section';
  static String scheduleSummary(int days, int minutes) =>
      '$days ${days == 1 ? 'day' : 'days'}/week · $minutes min';
  static String exerciseCount(int count) =>
      count == 1 ? '1 exercise' : '$count exercises';
}
