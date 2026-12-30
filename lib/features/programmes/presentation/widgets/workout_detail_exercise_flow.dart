import 'package:aedify/features/programmes/domain/programme_workout_detail_view_data.dart';
import 'package:aedify/features/programmes/presentation/workout_detail_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// One row of the workout detail list, with its tag and prescription line.
class WorkoutDetailRow {
  const WorkoutDetailRow({
    required this.exercise,
    required this.tag,
    required this.prescription,
    required this.inSuperset,
  });

  final ExerciseDetailItem exercise;
  final String tag;
  final String prescription;
  final bool inSuperset;

  /// Orders exercises with superset members kept together, then labels them
  /// `1, 2, A1, A2, 5…` as the design numbers them.
  static List<WorkoutDetailRow> build(List<ExerciseDetailItem> exercises) {
    final rows = <WorkoutDetailRow>[];
    final seenGroups = <String>{};
    var ordinal = 0;
    var groupIndex = 0;
    for (var index = 0; index < exercises.length; index++) {
      final groupId = exercises[index].supersetGroupId;
      if (groupId == null) {
        ordinal++;
        rows.add(
          WorkoutDetailRow(
            exercise: exercises[index],
            tag: '$ordinal',
            prescription: prescriptionFor(exercises[index]),
            inSuperset: false,
          ),
        );
        continue;
      }
      if (!seenGroups.add(groupId)) continue;
      final members =
          [
            for (var m = 0; m < exercises.length; m++)
              if (exercises[m].supersetGroupId == groupId) m,
          ]..sort((a, b) {
            final order = (exercises[a].supersetOrder ?? 0).compareTo(
              exercises[b].supersetOrder ?? 0,
            );
            return order == 0 ? a.compareTo(b) : order;
          });
      final letter = WorkoutDetailStrings.groupLetter(groupIndex++);
      for (var position = 0; position < members.length; position++) {
        ordinal++;
        final exercise = exercises[members[position]];
        final isLast = position == members.length - 1;
        rows.add(
          WorkoutDetailRow(
            exercise: exercise,
            tag: '$letter${position + 1}',
            prescription: prescriptionFor(
              exercise,
              superset: isLast
                  ? SupersetPosition.last
                  : SupersetPosition.member,
            ),
            inSuperset: true,
          ),
        );
      }
    }
    return rows;
  }

  /// `4 × 6–8 · RPE 8 · 2:30 rest`, leaving out parts that vary by set.
  static String prescriptionFor(
    ExerciseDetailItem exercise, {
    SupersetPosition superset = SupersetPosition.none,
  }) {
    if (exercise.sets.isEmpty) return AppStrings.noSetsYet;
    final working = exercise.sets
        .where((set) => set.setType != SetType.warmup.dbValue)
        .toList();
    final warmups = exercise.sets.length - working.length;
    final sets = working.isEmpty ? exercise.sets : working;
    final target = _uniform(
      sets.map(
        (set) => exercise.loggingType == ExerciseLoggingType.duration
            ? (set.durationSeconds == null
                  ? null
                  : '${set.durationSeconds}${AppStrings.secondsUnitAbbreviation}')
            : set.repsDisplay?.trim().replaceAll('-', '–'),
      ),
    );
    final effort = _uniform(
      sets.map((set) => set.rpeDisplay?.trim().replaceAll('-', '–')),
    );
    final rest = _uniform(sets.map((set) => set.restSeconds));
    return WorkoutDetailStrings.joined([
      target == null || target.isEmpty
          ? WorkoutDetailStrings.setCount(sets.length)
          : WorkoutDetailStrings.setsBy(sets.length, target),
      ?effort,
      if (warmups > 0) WorkoutDetailStrings.warmups(warmups),
      switch (superset) {
        SupersetPosition.member => WorkoutDetailStrings.supersetNote,
        SupersetPosition.last when rest != null && rest > 0 =>
          WorkoutDetailStrings.restAfterPair(rest),
        SupersetPosition.none when rest != null && rest > 0 =>
          WorkoutDetailStrings.rest(rest),
        _ => '',
      },
    ]);
  }

  static T? _uniform<T>(Iterable<T?> values) {
    final distinct = values.toSet();
    return distinct.length == 1 ? distinct.single : null;
  }
}

enum SupersetPosition { none, member, last }

/// v2 exercise list for the workout detail page (design `WorkoutDetail`).
class WorkoutDetailExerciseFlow extends StatelessWidget {
  const WorkoutDetailExerciseFlow({
    super.key,
    required this.exercises,
    required this.onExerciseTap,
  });

  final List<ExerciseDetailItem> exercises;
  final ValueChanged<int> onExerciseTap;

  @override
  Widget build(BuildContext context) {
    final rows = WorkoutDetailRow.build(exercises);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < rows.length; index++)
          Padding(
            padding: EdgeInsets.only(
              top: index == 0 ? 0 : AppWorkoutDetailTokens.rowGap,
            ),
            child: _ExerciseRow(
              key: ValueKey(('workout_detail_occurrence', index)),
              row: rows[index],
              onTap: () => onExerciseTap(rows[index].exercise.exerciseId),
            ),
          ),
      ],
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({super.key, required this.row, required this.onTap});

  final WorkoutDetailRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final superset = row.inSuperset;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: AppWorkoutDetailTokens.barWidth,
            decoration: BoxDecoration(
              color: superset ? semantic.iris : Colors.transparent,
              borderRadius: BorderRadius.circular(
                AppWorkoutDetailTokens.barRadius,
              ),
            ),
          ),
          AppWhiteSpace.wControlGap,
          Expanded(
            child: Material(
              color: cs.surfaceContainerLowest,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  AppWorkoutDetailTokens.rowRadius,
                ),
                side: BorderSide(color: semantic.line),
              ),
              child: Semantics(
                button: true,
                hint: AppStrings.exerciseGuide,
                child: InkWell(
                  key: Key(
                    'workout_detail_exercise_${row.exercise.exerciseId}',
                  ),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppWorkoutDetailTokens.rowHorizontal,
                      vertical: AppWorkoutDetailTokens.rowVertical,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: AppWorkoutDetailTokens.tagSize,
                          height: AppWorkoutDetailTokens.tagSize,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: superset
                                ? semantic.irisSoft
                                : semantic.surface2,
                            borderRadius: BorderRadius.circular(
                              AppWorkoutDetailTokens.tagRadius,
                            ),
                          ),
                          child: Text(
                            row.tag,
                            style: AppTextStyles.labelSm.copyWith(
                              fontWeight: FontWeight.w600,
                              color: superset ? semantic.iris : cs.onSurface,
                            ),
                          ),
                        ),
                        AppWhiteSpace.wControlGap,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.exercise.name,
                                style: AppTextStyles.bodyMd.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurface,
                                ),
                              ),
                              AppWhiteSpace.hXxs,
                              Text(
                                row.prescription,
                                key: Key(
                                  'workout_detail_prescription_${row.exercise.exerciseId}',
                                ),
                                style: AppTextStyles.labelSm.copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
