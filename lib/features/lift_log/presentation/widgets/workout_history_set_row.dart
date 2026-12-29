import 'package:aedify/shared/formatters/distance_formatter.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/lift_log/presentation/widgets/history_visuals.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_effort.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// One logged set: index (W for warm-ups) | "80 kg × 8" | "RPE 7".
/// Unlogged sets show their status and planned target instead. When
/// [onEdit] is set the row is tappable to correct the set.
class WorkoutHistorySetRow extends StatelessWidget {
  const WorkoutHistorySetRow({
    super.key,
    required this.item,
    this.onEdit,
    this.unit = PreferredUnit.metric,
    this.number,
  });
  final WorkoutHistorySetItem item;
  final VoidCallback? onEdit;
  final PreferredUnit unit;

  /// Working-set number shown in the index column (warm-ups show W);
  /// defaults to the stored set position.
  final int? number;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final position = number ?? item.setIndex + 1;
    final index = item.setType == SetType.warmup
        ? WorkoutHistoryStrings.warmupIndex
        : '$position';
    final logged = item.hasCompletedLog;
    final value = logged
        ? WorkoutHistoryFormat.actual(item, unit)
        : WorkoutHistoryFormat.planned(item, unit);
    final trailing = logged
        ? WorkoutHistoryFormat.effort(item)
        : item.skipped
        ? AppStrings.skipped
        : WorkoutHistoryStrings.notLogged;
    final numberStyle = AppTextStyles.bodyMd.copyWith(
      fontFamily: AppTextStyles.interTight,
      fontWeight: FontWeight.w600,
    );
    final valueText = Text(
      value,
      style: numberStyle.copyWith(
        color: logged ? cs.onSurface : cs.onSurfaceVariant,
        fontWeight: logged ? FontWeight.w600 : FontWeight.w400,
      ),
    );
    final effort = Padding(
      padding: const EdgeInsets.only(
        top: AppWorkoutHistoryTokens.effortTopOffset,
      ),
      child: Text(
        trailing,
        textAlign: HistoryLayout.largeText(context)
            ? TextAlign.start
            : TextAlign.end,
        style: AppTextStyles.bodySm.copyWith(
          fontFamily: AppTextStyles.interTight,
          color: cs.onSurfaceVariant,
        ),
      ),
    );
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppWorkoutHistoryTokens.setRowVertical,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppWorkoutHistoryTokens.setIndexWidth,
                child: Text(
                  index,
                  semanticsLabel: item.setType == SetType.warmup
                      ? AppStrings.warmupSet
                      : AppStrings.setNumberLabel(position),
                  style: numberStyle.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
              AppWhiteSpace.wSm,
              Expanded(
                child: HistoryLayout.largeText(context)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [valueText, if (trailing.isNotEmpty) effort],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: valueText),
                          if (trailing.isNotEmpty) ...[
                            AppWhiteSpace.wSm,
                            Expanded(flex: 2, child: effort),
                          ],
                        ],
                      ),
              ),
            ],
          ),
          if (item.notes?.trim().isNotEmpty ?? false)
            Padding(
              padding: const EdgeInsets.only(
                left: AppWorkoutHistoryTokens.setIndexWidth + AppSpacing.sm,
                top: AppSpacing.xxs,
              ),
              child: Text(
                item.notes!,
                style: AppTextStyles.bodySm.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
    if (onEdit == null) return row;
    return Semantics(
      button: true,
      hint: WorkoutHistoryStrings.correctSet,
      child: InkWell(
        key: ValueKey('history_correct_${item.id}'),
        onTap: onEdit,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizing.minTouchTarget,
          ),
          child: Align(alignment: Alignment.centerLeft, child: row),
        ),
      ),
    );
  }
}

/// Set values in the user's units.
abstract final class WorkoutHistoryFormat {
  /// "80 kg × 8", "12 reps", "45 s · 400 m", "2 km · 600 s · 5:00 /km".
  static String actual(WorkoutHistorySetItem item, PreferredUnit unit) =>
      _values(
        unit,
        type: item.resolvedLoggingType,
        reps: item.actualReps == null ? null : '${item.actualReps}',
        weightKg: item.actualWeightKg,
        seconds: item.actualDurationSeconds,
        meters: item.actualDistanceMeters,
      );

  /// "Planned 80 kg × 8–10", or empty when nothing was prescribed.
  static String planned(WorkoutHistorySetItem item, PreferredUnit unit) {
    final value = _values(
      unit,
      type: item.resolvedLoggingType,
      reps: _plannedReps(item),
      weightKg: item.prescribedWeightKg,
      seconds: item.prescribedDurationSeconds,
      meters: item.prescribedDistanceMeters,
    );
    return value.isEmpty ? '' : WorkoutHistoryStrings.planned(value);
  }

  /// "RPE 7", "RPE 8.5", or empty.
  static String effort(WorkoutHistorySetItem item) {
    final rpe = item.actualRpe ?? SetEffort.rpeFromRir(item.actualRir);
    return rpe == null ? '' : WorkoutHistoryStrings.rpe(number(rpe));
  }

  /// Whole numbers without decimals, otherwise one decimal.
  static String number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  static String _values(
    PreferredUnit unit, {
    required ExerciseLoggingType type,
    required String? reps,
    required double? weightKg,
    required int? seconds,
    required double? meters,
  }) {
    if (type == ExerciseLoggingType.durationWeight) {
      final time = seconds == null
          ? null
          : WorkoutHistoryStrings.measured(
              '$seconds',
              AppStrings.secondsUnitAbbreviation,
            );
      if (time == null) return '';
      return weightKg != null && weightKg > 0
          ? WorkoutHistoryStrings.weightTimesTime(
              number(unit.toDisplayWeight(weightKg)),
              unit.weightUnit,
              time,
            )
          : time;
    }
    if (type == ExerciseLoggingType.duration ||
        type == ExerciseLoggingType.distance) {
      final time = seconds == null
          ? null
          : WorkoutHistoryStrings.measured(
              '$seconds',
              AppStrings.secondsUnitAbbreviation,
            );
      final distance = meters == null
          ? null
          : DistanceFormatter.label(meters, unit);
      final pace = type == ExerciseLoggingType.distance
          ? DistanceFormatter.pace(metres: meters, seconds: seconds, unit: unit)
          : null;
      final parts = type == ExerciseLoggingType.distance
          ? [distance, time, pace]
          : [time, distance];
      return parts.nonNulls.join(' · ');
    }
    if (reps == null) return '';
    if (type == ExerciseLoggingType.repsWeight &&
        weightKg != null &&
        weightKg > 0) {
      return WorkoutHistoryStrings.weightTimesReps(
        number(unit.toDisplayWeight(weightKg)),
        unit.weightUnit,
        reps,
      );
    }
    final count = int.tryParse(reps);
    return count == null
        ? WorkoutHistoryStrings.measured(
            reps,
            AppStrings.repsLabel.toLowerCase(),
          )
        : WorkoutHistoryStrings.reps(count);
  }

  static String? _plannedReps(WorkoutHistorySetItem item) {
    if (item.prescribedRepsExact != null) return '${item.prescribedRepsExact}';
    final min = item.prescribedRepsMin;
    final max = item.prescribedRepsMax;
    if (min != null && max != null) return min == max ? '$min' : '$min–$max';
    return min?.toString() ?? max?.toString();
  }
}
