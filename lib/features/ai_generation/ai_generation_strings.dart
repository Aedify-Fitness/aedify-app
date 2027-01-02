/// Copy for generating workouts and programs with AI.
abstract final class AiGenerationStrings {
  // Entry points.
  static const generateWithAi = 'Generate with AI';
  static const generateProgramme = 'Generate a program';
  static const generateWorkout = 'Generate a workout';
  static const regenerateWithMaxes = 'Regenerate with my latest 1RMs';
  static const generateFresh = 'Generate a fresh program';

  // Form.
  static const formIntro =
      'You review and edit the draft before anything is saved.';
  static const today = 'Today only';
  static const programme = 'Program';
  static const goals = 'Goals';
  static const pickAny = '· pick any';
  static const optional = '· optional';
  static const trainingDays = 'Training days';
  static const weeks = 'Length';
  static String weekCount(int weeks) => '$weeks weeks';
  static const fewerWeeks = 'Fewer weeks';
  static const moreWeeks = 'More weeks';
  static const sessionLength = 'Session length';
  static String minutes(int minutes) => '$minutes min';
  static const equipment = 'Equipment';
  static const bodyweight = 'Bodyweight';
  static const plates = 'Weight plates';
  static const vitruvian = 'Vitruvian';
  static const otherEquipment = 'Other';
  static const focus = 'Focus';
  static const specificMuscles = 'Specific muscles';
  static const fullBody = 'Full body';
  static const upper = 'Upper';
  static const lower = 'Lower';
  static const push = 'Push';
  static const pull = 'Pull';
  static const legs = 'Legs';
  static const intent = 'What should this session do?';
  static const intentHint = 'Heavy top sets, then a pump';
  static const note = 'Anything else to know?';
  static const noteHint = 'Slept badly, shoulder feels tight';
  static const noteSent = 'Sent to your AI provider with this request.';
  static const warmup = 'Include a warm-up';
  static const cooldown = 'Include a cool-down';
  static const periodisation = 'How training changes over time';
  static const periodisationAuto = 'Let AI choose';
  static const linear = 'Linear';
  static const block = 'Block';
  static const undulating = 'Undulating';
  static const generate = 'Generate';
  static const back = 'Cancel';
  static String standsInFor(String workout) =>
      'You have $workout planned today. This session stands in for it; your '
      'program does not change.';
  static const strengthLocked =
      'Strength loads need a starting point. Add your bodyweight, a one-rep '
      'max, or log a few sets first.';
  static const addStrengthData = 'Add to profile';
  static const needGoal = 'Pick at least one goal.';
  static const needDays = 'Pick at least one training day.';
  static const needEquipment = 'Pick the equipment you can use.';
  static const loadFailed = 'Could not load your profile.';
  static const noProfile = 'Finish setting up your profile first.';
  static String repeatingFrom(String name) =>
      'Based on $name, with your latest one-rep maxes and training.';

  // Beginner choice.
  static const beginnerTitle = 'Choose your path';
  static const beginnerIntro =
      'Both suit your first months of lifting. You can switch later by '
      'generating a new program.';
  static const pathA = 'Path A · Classic linear';
  static const pathABody =
      'A few big lifts, kept the same, with a little more weight each '
      'week. The simplest way to get strong.';
  static const pathB = 'Path B · Made for you';
  static const pathBBody =
      'Built around your goals, equipment and time, with more variety and '
      'planned lighter weeks.';
  static const choosePathA = 'Start with Path A';
  static const choosePathB = 'Start with Path B';
  static const explainPaths = 'Help me choose';
  static const aiAdvice = 'Your AI trainer says';

  // Run sheet.
  static const buildingWorkout = 'Building your workout';
  static const buildingProgramme = 'Building your program';

  static const openFailed = 'Could not open the draft. Try again.';

  // Review.
  static const review = 'Review draft';
  static const nothingToReview = 'No draft to review';
  static const nothingToReviewHint =
      'Drafts are kept only until you leave. Generate a new one to continue.';
  static const name = 'Name';
  static const nameRequired = 'Give it a name.';
  static const untitledWorkout = 'Workout';
  static const untitledProgramme = 'Program';
  static const strengthHypertrophy = 'Strength + Hypertrophy';
  static const powerbuilding = 'Powerbuilding';
  static const inspiredBy =
      'Inspired by general strength and muscle-building principles. It is not '
      'a copy of any published program.';
  static const checked = 'Passed all checks';
  static const checkedAfterRepair = 'Passed all checks after one correction';
  static String checkedWithNotes(int count) =>
      count == 1 ? 'Passed with 1 note' : 'Passed with $count notes';
  static const checkStatus = 'Checks';
  static const madeWith = 'Made with';
  static const restRaised = 'Very short rests were raised to 30 seconds.';
  static const nameCorrected = 'Exercise names were matched to your library.';
  static const deloadSpacing =
      'Lighter weeks are further apart than usual. Take one early if you '
      'feel worn down.';
  static const manyWarmups = 'Some exercises have more warm-ups than usual.';
  static const primaryInSuperset = 'A main lift is part of a superset.';
  static const maxTest =
      'This includes testing your max, which you did not ask for. Ask for '
      'changes if you would rather not.';
  static const missingCardio =
      'Some weeks have no cardio, which usually helps with losing weight.';
  static const lowFrequency =
      'Some weeks train a major muscle fewer than two times.';
  static const routineChanged =
      'This differs from the classic beginner routine, which trains push, '
      'pull and legs in every workout, with a barbell if you have one.';
  static const calibration =
      'Some weights are estimates. Start there, and adjust after your first '
      'working set.';
  static const calibrationNote = 'Estimate. Adjust after your first set.';
  static String percentOfMax(String percent) => '$percent% of your 1RM';
  static String percentWithoutMax(String percent) =>
      '$percent% of your 1RM. Pick a weight that matches the target effort.';
  static String fewMainExercises(int count) =>
      'This workout has $count main ${count == 1 ? 'exercise' : 'exercises'}. '
      'Most sessions have 4 to 8.';
  static const workouts = 'Workouts';
  static const schedule = 'Schedule';
  static const plan = 'Plan';
  static const previousWeek = 'Previous week';
  static const nextWeek = 'Next week';
  static String weekOf(int week, int total) => 'Week $week of $total';
  static const deload = 'Deload';
  static const taper = 'Taper';
  static const testWeek = 'Test';
  static const strengthWeek = 'Strength';
  static const hypertrophyWeek = 'Hypertrophy';
  static const progression = 'How it progresses';
  static const deloads = 'Lighter weeks';
  static const noDeloads = 'None planned. The weight rises until you stall.';
  static String deloadWeeks(List<int> weeks) => weeks.length == 1
      ? 'Week ${weeks.single}'
      : 'Weeks ${weeks.take(weeks.length - 1).join(', ')} and ${weeks.last}';
  static String increments(String upper, String lower) =>
      'Upper body +$upper, lower body +$lower per week when you hit your reps';
  static const progressByReps =
      'Add reps first. When you reach the top of the range, add weight.';
  static const missedReps =
      'Miss your reps and the next session keeps the same weight.';
  static const notes = 'Notes';
  static const warmupSet = 'Warm-up';
  static const workingSet = 'Working';
  static String supersetLabel(int index) =>
      'Superset ${String.fromCharCode('A'.codeUnitAt(0) + index)}';
  static const primaryLift = 'Primary lift';
  static const secondaryLift = 'Secondary lift';
  static const accessory = 'Accessory';
  static const conditioning = 'Conditioning';
  static const mobility = 'Mobility / Recovery';
  static String exerciseCount(int count) =>
      count == 1 ? '1 exercise' : '$count exercises';
  static String reps(String reps) => '$reps reps';
  static String seconds(int seconds) => '$seconds s';
  static String metres(String metres) => '$metres m';
  static String rpe(String value) => 'RPE $value';
  static String rir(int value) => '$value RIR';
  static String rest(int seconds) => 'Rest ${seconds}s';
  static const bodyweightLoad = 'bodyweight';
  static String tempo(String value) => 'Tempo $value';

  // Editing.
  static const editExercise = 'Edit exercise';
  static const workingSets = 'Working sets';
  static const repsPerSet = 'Reps per set';
  static const timePerSet = 'Time per set';
  static const weightField = 'Working weight';
  static const restField = 'Rest';
  static const fewer = 'Less';
  static const more = 'More';
  static const swap = 'Swap exercise';
  static const removeExercise = 'Remove exercise';
  static const swapped = 'Swapped by you. Pick a weight that feels right.';
  static const lastExercise = 'A workout needs at least one exercise.';
  static const apply = 'Apply';

  // Actions.
  static const saveWorkout = 'Save workout';
  static const saveProgramme = 'Save program';
  static const startNow = 'Start now';
  static const regenerate = 'Ask for changes';
  static const regenerateHint = 'More back work, no barbell on Fridays';
  static const regenerateBody =
      'Your AI provider builds a new draft. This one is replaced, including '
      'your edits.';
  static const regenerateAction = 'Generate again';
  static const discardTitle = 'Discard this draft?';
  static const discardBody = 'It has not been saved.';
  static const discard = 'Discard draft';
  static const discardShort = 'Discard';
  static const keepReviewing = 'Keep reviewing';
  static const workoutSaved = 'Workout saved';
  static const programmeSaved = 'Program saved';
  static const saveFailed = 'Could not save. Nothing was stored. Try again.';
  static const invalidDraft =
      'Something in this draft is incomplete. Check each exercise has a '
      'working set.';
}
