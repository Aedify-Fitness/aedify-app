/// Copy for the v2 programme builder (designs `ProgBuild*`).
abstract final class ProgrammeBuilderStrings {
  static const newProgram = 'New program';
  static const editProgram = 'Edit program';
  static const duplicateProgram = 'Duplicate program';
  static const saveDraft = 'Save draft';
  static const cancel = 'Cancel';
  static const back = 'Back';

  static const stepDetails = 'Details';
  static const stepBlocks = 'Blocks';
  static const stepSchedule = 'Schedule';
  static const stepWorkouts = 'Workouts';
  static const stepReview = 'Review';
  static const steps = [
    stepDetails,
    stepBlocks,
    stepSchedule,
    stepWorkouts,
    stepReview,
  ];
  static String stepOf(int step) => 'Step ${step + 1} of ${steps.length}';

  static const nextBlocks = 'Next: Training blocks';
  static const nextSchedule = 'Next: Weekly schedule';
  static const nextWorkouts = 'Next: Define workouts';
  static const nextReview = 'Next: Review & publish';
  static const publish = 'Publish program';

  // Details
  static const detailsTitle = 'Program details';
  static const detailsSubtitle =
      'Name it and set the basics. You can change all of this later.';
  static const programName = 'Program name';
  static const description = 'Description';
  static const optional = '(optional)';
  static const descriptionHint = 'What this block is for';
  static const primaryGoal = 'Primary goal';
  static const moreGoals = 'More goals';
  static const fewerGoals = 'Fewer goals';
  static const duration = 'Duration';
  static const durationHint = 'Split into blocks on the next step';
  static const fewerWeeks = 'Fewer weeks';
  static const moreWeeks = 'More weeks';
  static const equipment = 'Equipment';
  static const fromProfile = '· from your profile';
  static const editEquipment = 'Edit';
  static const equipmentTitle = 'Equipment';
  static const equipmentSubtitle = 'What this program can use.';
  static const noEquipment = 'No equipment set';
  static String weeks(int count) => count == 0 ? '—' : '$count';
  static String weeksLabel(int count) =>
      '$count ${count == 1 ? 'week' : 'weeks'}';

  // Blocks
  static const blocksTitle = 'Training blocks';
  static const blocksSubtitle =
      'Organise your program into focused blocks of consecutive weeks.';
  static const addBlock = '+ Add training block';
  static const blockName = 'Block name';
  static const blockNameHint = 'e.g. Accumulation';
  static const length = 'Length';
  static const trainingFocus = 'Training focus';
  static const trainingDays = 'Training days';
  static const progressionNotes = 'Progression notes';
  static const progressionHint = 'How you want to progress in this block';
  static const noBlocks = 'Add a block to set up your weeks.';
  static const dayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static String blockLength(int weeks) => '$weeks wk';
  static String blockHeader(int number, String range) =>
      'Block $number · $range';
  static String blockTitle(int number, String name) =>
      name.trim().isEmpty ? 'Block $number' : 'Block $number · ${name.trim()}';
  static String blockMeta(String range, String focus, int days) => [
    range,
    focus,
    if (days > 0) '$days ${days == 1 ? 'day' : 'days'}',
  ].join(' · ');
  static String barLabel(int first, int last) =>
      first == last ? 'W$first' : 'W$first–$last';
  static String barSemantics(int weeks, int blocks) =>
      '$weeks ${weeks == 1 ? 'week' : 'weeks'} split into $blocks '
      '${blocks == 1 ? 'block' : 'blocks'}';
  static String dayToggle(String day, bool on) =>
      '$day, ${on ? 'training day' : 'not a training day'}';

  // Schedule
  static const scheduleTitle = 'Weekly schedule';
  static const scheduleSubtitle =
      'Assign a workout to each training day. Weeks repeat unless you change '
      'them.';
  static const weeksTitle = 'Weeks';
  static const deloadLegend = 'Deload week · loads drop to about 60%';
  static const weekGridHint = 'Tap the selected week again for week options.';
  static const rest = 'Rest';
  static const trainingNoWorkout = 'Training day · no workout yet';
  static const chooseWorkout = 'Choose a workout';
  static const changeWorkout = 'Change workout';
  static const trainingWithoutWorkout = 'Training day, choose later';
  static const makeRestDay = 'Make it a rest day';
  static const clearWorkout = 'Clear workout';
  static const repeatInBlock = 'Repeat in this block';
  static const weekOptions = 'Week options';
  static const duplicateWeek = 'Duplicate week';
  static const duplicateWeekHint = 'Adds a copy after the last week.';
  static const markDeload = 'Mark as deload week';
  static const markNormal = 'Mark as normal week';
  static const removeWeek = 'Remove week';
  static String week(int number) => 'Week $number';
  static String weekBlock(int number, String? block) =>
      block == null || block.trim().isEmpty
      ? 'Week $number'
      : 'Week $number · ${block.trim()}';
  static String weekCell(
    int number, {
    required bool selected,
    bool deload = false,
  }) => [
    'Week $number',
    if (deload) 'deload',
    if (selected) 'selected',
  ].join(', ');
  static String dayRow(String day, String content) => '$day, $content';

  // Workouts
  static const workoutsTitle = 'Define workouts';
  static const workoutsSubtitle =
      'Choose a workout day to edit its exercises and targets.';
  static const noTrainingDays =
      'This week has no training days yet. Add them in Weekly schedule.';
  static const choose = 'Choose';
  static const reorder = 'Reorder';
  static const done = 'Done';
  static const change = 'Change';
  static const addExercise = '+ Add exercise';
  static const superset = 'Superset';
  static const noExercises = 'No exercises yet. Add some to get started.';
  static const unassignedHint =
      'Choose a workout for this day to edit its exercises.';
  static const removeExercise = 'Remove exercise';
  static const exerciseNotes = 'Notes';
  static const exerciseNotesHint = 'Cues, tempo or setup';
  static const repeatCopied = 'Copied to every matching day in this block.';
  static String weekPill(int number) => 'W$number';
  static String workoutTitle(String day, String name) => '$day · $name';
  static String workoutMeta(int exercises, int sets) =>
      '$exercises ${exercises == 1 ? 'exercise' : 'exercises'} · '
      '$sets ${sets == 1 ? 'set' : 'sets'}';
  static String repeatHint(String day, String? block) =>
      'Copy to every $day${block == null || block.trim().isEmpty ? ' in this block' : ' in ${block.trim()}'}. '
      'Each copy stays editable.';
  static String exerciseLine(int sets, String? target, String? effort) {
    final head = target == null
        ? '$sets ${sets == 1 ? 'set' : 'sets'}'
        : '$sets × $target';
    return effort == null ? head : '$head · $effort';
  }

  static String rpe(String value) =>
      value.startsWith('RIR') ? value : 'RPE $value';
  static String slotCell(String day, String name, {required bool selected}) =>
      '$day, $name${selected ? ', selected' : ''}';

  // Review
  static const reviewTitle = 'Review & publish';
  static const reviewSubtitle =
      'Check the structure before adding it to your library.';
  static const daysPerWeek = 'Days/week';
  static const workouts = 'Workouts';
  static const deload = 'Deload';
  static const architecture = 'Program architecture';
  static const workload = 'Weekly workload';
  static const workloadUnit = 'Working sets / week';
  static const intensity = 'Intensity (avg target RPE)';
  static const averageSets = 'Average working sets / week';
  static const privateLocal = 'Private (local).';
  static const privateLocalBody =
      ' Saved to your library on this device and available offline.';
  static const noBlocksYet = 'No training blocks yet.';
  static String heroMeta(String? goal, int weeks) =>
      goal == null || goal.trim().isEmpty
      ? weeksLabel(weeks)
      : '$goal · ${weeksLabel(weeks)}';
  static String days(int min, int max) => min == max ? '$min' : '$min–$max';
  static String unique(int count) => '$count unique';
  static String deloadWeeks(int count) =>
      count == 0 ? 'None' : '$count ${count == 1 ? 'week' : 'weeks'}';
  static String phaseMeta(String focus, String notes) =>
      notes.trim().isEmpty ? focus : '$focus · ${notes.trim()}';
  static String workloadSemantics(List<int> sets, Set<int> deload) =>
      'Working sets per week: ${[for (var i = 0; i < sets.length; i++) deload.contains(i) ? '${sets[i]} (deload)' : '${sets[i]}'].join(', ')}';
}
