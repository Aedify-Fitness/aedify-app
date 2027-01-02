import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/application/generation_providers.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:aedify/features/profile/domain/profile_view_data.dart';
import 'package:aedify/shared/domain/enum_codec.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the generator was opened.
typedef GenerationEntry = ({
  GenerationScope scope,

  /// The program to rebuild with current maxes, if any.
  String? fromProgrammeId,
});

class GenerationForm {
  const GenerationForm({
    required this.request,
    required this.goalChoices,
    required this.isBeginner,
    required this.hasStrengthBasis,
    this.sourceName,
    this.showGaps = false,
  });

  final GenerationRequest request;

  /// The three main goals, plus others the profile already has.
  final List<GoalTag> goalChoices;
  final bool isBeginner;
  final bool hasStrengthBasis;
  final String? sourceName;

  /// Set after the first try to generate with something missing.
  final bool showGaps;

  Set<GenerationGap> get gaps =>
      request.gaps(hasStrengthBasis: hasStrengthBasis);

  /// Beginners pick a path before a program is built (PRD FR-3.2).
  bool get needsPathChoice => isBeginner && request.isProgramme;

  GenerationForm copyWith({
    GenerationRequest? request,
    bool? hasStrengthBasis,
    bool? showGaps,
  }) => GenerationForm(
    request: request ?? this.request,
    goalChoices: goalChoices,
    isBeginner: isBeginner,
    hasStrengthBasis: hasStrengthBasis ?? this.hasStrengthBasis,
    sourceName: sourceName,
    showGaps: showGaps ?? this.showGaps,
  );
}

/// The generator form, filled in from the profile. Null state value means
/// there is no profile yet. Changes here never touch the profile.
class GenerationFormController extends AsyncNotifier<GenerationForm?> {
  GenerationFormController(this._entry);

  static const _mainGoals = [
    GoalTag.buildMuscle,
    GoalTag.loseWeight,
    GoalTag.increaseStrength,
  ];
  static const _repeatWish =
      'Rebuild this program with the current one-rep maxes and recent '
      'training. Keep what still fits.';

  final GenerationEntry _entry;

  @override
  Future<GenerationForm?> build() async {
    final profile = await ref
        .read(AppProviders.profileRepositoryProvider)
        .getProfile();
    if (profile == null) return null;
    final athlete = await ref
        .read(AppProviders.aiAthleteContextReaderProvider)
        .read();
    final source = _entry.fromProgrammeId == null
        ? null
        : await ref
              .read(AppProviders.programmeRepositoryProvider)
              .getProgramme(_entry.fromProgrammeId!);
    final hasBasis = athlete?.hasStrengthBasis ?? false;
    var request = source == null
        ? await _fromProfile(profile)
        : await _fromProgramme(source, profile);
    if (!hasBasis) {
      request = request.copyWith(
        goals: request.goals.difference({GoalTag.increaseStrength}),
      );
    }
    return GenerationForm(
      request: request,
      goalChoices: [
        ..._mainGoals,
        for (final goal in GoalTag.values)
          if (!_mainGoals.contains(goal) &&
              {...profile.goals, ...request.goals}.contains(goal))
            goal,
      ],
      isBeginner: athlete?.isBeginner ?? true,
      hasStrengthBasis: hasBasis,
      sourceName: source?.program.name,
    );
  }

  void change(GenerationRequest Function(GenerationRequest request) edit) {
    final form = state.asData?.value;
    if (form == null) return;
    state = AsyncData(form.copyWith(request: edit(form.request)));
  }

  /// True when the request can be sent; otherwise points out what is missing.
  bool check() {
    final form = state.asData?.value;
    if (form == null) return false;
    if (form.gaps.isEmpty) return true;
    state = AsyncData(form.copyWith(showGaps: true));
    return false;
  }

  /// Looks again after the user visited the profile, keeping their choices.
  Future<void> refreshStrengthBasis() async {
    final athlete = await ref
        .read(AppProviders.aiAthleteContextReaderProvider)
        .read();
    if (!ref.mounted) return;
    final form = state.asData?.value;
    if (form == null || athlete == null) return;
    state = AsyncData(
      form.copyWith(hasStrengthBasis: athlete.hasStrengthBasis),
    );
  }

  Future<GenerationRequest> _fromProfile(ProfileViewData profile) async =>
      GenerationRequest(
        scope: _entry.scope,
        goals: profile.goals,
        trainingDays: profile.trainingDays.toSet(),
        sessionMinutes: _nearestLength(profile.targetSessionLengthMinutes),
        equipment: profile.equipmentAccess.isEmpty
            ? const {EquipmentTag.bodyweight}
            : profile.equipmentAccess,
        replacesTodaysWorkout: await _todaysWorkout(),
      );

  Future<GenerationRequest> _fromProgramme(
    ProgrammeAggregate source,
    ProfileViewData profile,
  ) async {
    final program = source.program;
    final base = await _fromProfile(profile);
    final firstWeek = source.weeks
        .where((week) => week.weekNumber == 1)
        .firstOrNull;
    final workouts = [
      for (final workout in source.workouts)
        if (workout.programWeekId == firstWeek?.id &&
            workout.status != 'removed')
          workout,
    ];
    final days = {
      for (final workout in workouts)
        if (workout.scheduledDayIndex case final index?
            when index >= 0 && index < TrainingDay.values.length)
          TrainingDay.values[index],
    };
    final goals = EnumCodec.decodeSet(program.goalTagsJson, GoalTag.fromDb);
    final equipment = EnumCodec.decodeSet(
      program.equipmentJson,
      EquipmentTag.fromDb,
    );
    final facts = await ref.read(GenerationProviders.facts).read({
      for (final exercise in source.exercises) exercise.exerciseId,
    });
    return base.copyWith(
      scope: GenerationScope.programme,
      goals: goals.isEmpty ? null : goals,
      equipment: equipment.isEmpty ? null : equipment,
      trainingDays: days.isEmpty ? null : days,
      weeks: (program.weeksTotal ?? GenerationRequest.defaultWeeks).clamp(
        GenerationRequest.minWeeks,
        GenerationRequest.maxWeeks,
      ),
      sessionMinutes: program.sessionLengthMinutes == null
          ? null
          : _nearestLength(program.sessionLengthMinutes),
      periodisation: PeriodisationModel.fromDb(program.periodisationModel),
      feedback: GenerationFeedback(
        text: _repeatWish,
        previousOutline: [
          for (final workout in workouts)
            '${workout.name}: ${[for (final exercise in source.exercises)
              if (exercise.programWorkoutId == workout.id) ?facts[exercise.exerciseId]?.name].join(', ')}',
        ].join('\n'),
      ),
    );
  }

  Future<String?> _todaysWorkout() async {
    try {
      final library = await ref.read(
        AppProviders.programmeLibraryControllerProvider.future,
      );
      final active = library.items.where((item) => item.active).firstOrNull;
      if (active == null) return null;
      final sync = await ref.read(
        AppProviders.programmeSyncProvider(active.id).future,
      );
      final id = sync?.resolution.todayWorkoutId;
      return sync?.aggregate.workouts
          .where((workout) => workout.id == id)
          .firstOrNull
          ?.name;
    } on Object {
      // Only context for the request; the form works without it.
      return null;
    }
  }

  static int _nearestLength(int? minutes) => minutes == null
      ? 60
      : GenerationRequest.sessionLengths.reduce(
          (a, b) => (a - minutes).abs() <= (b - minutes).abs() ? a : b,
        );
}
