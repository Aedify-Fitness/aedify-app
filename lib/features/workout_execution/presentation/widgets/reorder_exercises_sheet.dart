import 'package:aedify/features/workout_execution/domain/workout_runner_block.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// "Reorder exercises": drag the workout's exercises into a new order. A
/// superset moves as one row. Done returns every session exercise id in
/// the new order; closing changes nothing.
class ReorderExercisesSheet extends StatefulWidget {
  const ReorderExercisesSheet({super.key, required this.exercises});

  final List<WorkoutRunnerExerciseItem> exercises;

  static Future<List<String>?> show(
    BuildContext context,
    List<WorkoutRunnerExerciseItem> exercises,
  ) => AppSheetPanel.show<List<String>>(
    context,
    ReorderExercisesSheet(exercises: exercises),
  );

  /// The session's blocks in order: each superset once, where its first
  /// member sits.
  static List<WorkoutRunnerBlock> blocks(
    List<WorkoutRunnerExerciseItem> exercises,
  ) {
    const resolver = WorkoutRunnerBlockResolver();
    final placed = <String>{};
    final blocks = <WorkoutRunnerBlock>[];
    for (final exercise in exercises) {
      if (placed.contains(exercise.id)) continue;
      final block = resolver.blockFor(exercises, exercise);
      placed.addAll(block.members.map((member) => member.id));
      blocks.add(block);
    }
    return blocks;
  }

  @override
  State<ReorderExercisesSheet> createState() => _ReorderExercisesSheetState();
}

class _ReorderExercisesSheetState extends State<ReorderExercisesSheet> {
  late final List<WorkoutRunnerBlock> _blocks = ReorderExercisesSheet.blocks(
    widget.exercises,
  );

  static String _name(WorkoutRunnerBlock block) => block.isSuperset
      ? WorkoutSheetStrings.supersetPair(
          block.members.map((member) => member.exerciseName).join(' + '),
        )
      : block.members.single.exerciseName;

  @override
  Widget build(BuildContext context) => AppSheetPanel(
    title: WorkoutSheetStrings.reorderTitle,
    subtitle: WorkoutSheetStrings.reorderSubtitle,
    children: [
      ReorderableListView(
        key: const ValueKey('workout_runner_reorder_list'),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        onReorderItem: (from, to) => setState(() {
          _blocks.insert(to, _blocks.removeAt(from));
        }),
        children: [
          for (final (index, block) in _blocks.indexed)
            _ReorderRow(
              key: ValueKey('workout_runner_reorder_${block.members.first.id}'),
              index: index,
              label: _name(block),
              superset: block.isSuperset,
            ),
        ],
      ),
      AppWhiteSpace.hMd,
      FilledButton(
        key: const ValueKey('workout_runner_reorder_done'),
        style: AppPillButtons.primary(context).copyWith(
          minimumSize: const WidgetStatePropertyAll(
            Size.fromHeight(AppWorkoutSheetTokens.buttonHeight),
          ),
        ),
        onPressed: () => context.pop<List<String>>([
          for (final block in _blocks)
            for (final member in block.members) member.id,
        ]),
        child: const Text(AppStrings.done),
      ),
    ],
  );
}

class _ReorderRow extends StatelessWidget {
  const _ReorderRow({
    super.key,
    required this.index,
    required this.label,
    required this.superset,
  });

  final int index;
  final String label;
  final bool superset;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return Material(
      color: cs.surfaceContainerLowest,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppWorkoutSheetTokens.reorderRowHeight,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: semantic.line)),
        ),
        child: Row(
          children: [
            Container(
              width: AppWorkoutRunnerTokens.upNextTagSize,
              height: AppWorkoutRunnerTokens.upNextTagSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: superset ? semantic.irisSoft : semantic.surface2,
                borderRadius: BorderRadius.circular(
                  AppWorkoutRunnerTokens.upNextTagRadius,
                ),
              ),
              child: Text(
                '${index + 1}',
                style: AppTextStyles.labelSm.copyWith(
                  fontFamily: AppTextStyles.interTight,
                  fontWeight: FontWeight.w600,
                  color: superset ? semantic.iris : cs.onSurfaceVariant,
                ),
              ),
            ),
            AppWhiteSpace.wControlGap,
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.labelMd.copyWith(
                  fontSize: AppFontSizes.body,
                  color: cs.onSurface,
                ),
              ),
            ),
            ReorderableDragStartListener(
              index: index,
              child: Semantics(
                label: WorkoutSheetStrings.moveHandle(label),
                child: SizedBox.square(
                  dimension: AppSizing.minTouchTarget,
                  child: Center(
                    child: SvgPicture.asset(
                      OutlinedSvgAssets.bars2,
                      width: AppSizing.iconSm,
                      height: AppSizing.iconSm,
                      colorFilter: ColorFilter.mode(
                        cs.onSurfaceVariant,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
