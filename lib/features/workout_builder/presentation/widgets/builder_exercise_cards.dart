import 'package:aedify/features/workout_builder/domain/set_arrangement.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/domain/superset_settings.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_exercise_draft.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_set_grid.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Edits the builder card actions route to.
abstract interface class BuilderExerciseActions {
  void expand(String exerciseId);
  void collapse();
  void remove(String exerciseId);
  void duplicate(String exerciseId);
  void removeFromSuperset(String exerciseId);
  void moveInSuperset(String exerciseId, int newOrder);
  void addSet(String exerciseId);
  void updateSet(String exerciseId, SetPrescriptionDraft set);
  void removeSet(String exerciseId, String setId);
  void arrangeSet(String exerciseId, String setId, SetArrangement arrangement);
  void pickRest(WorkoutBuilderExerciseDraft exercise);
  void updateNotes(String exerciseId, String? notes);
}

/// Summary text for collapsed cards and superset rows.
abstract final class BuilderExerciseSummary {
  static List<SetPrescriptionDraft> working(WorkoutBuilderExerciseDraft e) =>
      e.sets.where((s) => s.setType != SetType.warmup).toList();

  static String? reps(WorkoutBuilderExerciseDraft e) {
    final sets = working(e);
    if (sets.isEmpty) return null;
    final text = BuilderSetFormat.reps(sets.first).replaceAll('-', '–');
    return text.isEmpty ? null : text;
  }

  static String collapsed(WorkoutBuilderExerciseDraft e) {
    final r = reps(e);
    return WorkoutBuilderStrings.setsSummary(
      working(e).length,
      r == null ? null : WorkoutBuilderStrings.repsTarget(r),
    );
  }

  static String member(WorkoutBuilderExerciseDraft e, String? nextTag) {
    final sets = working(e);
    final r = reps(e);
    final head = r == null
        ? WorkoutBuilderStrings.setsSummary(sets.length, null)
        : '${sets.length} × $r';
    if (nextTag == null) return head;
    final rest = sets.isEmpty ? null : sets.last.restSeconds;
    return '$head · ${rest == null || rest == 0 ? WorkoutBuilderStrings.noRestBefore(nextTag) : WorkoutBuilderStrings.restBefore(rest, nextTag)}';
  }
}

/// Small tinted SVG used across builder cards.
class BuilderIcon extends StatelessWidget {
  const BuilderIcon(this.asset, {super.key, this.color, this.size});

  final String asset;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    asset,
    width: size ?? AppSizing.iconSm,
    height: size ?? AppSizing.iconSm,
    colorFilter: ColorFilter.mode(
      color ?? context.colorScheme.onSurfaceVariant,
      BlendMode.srcIn,
    ),
  );
}

/// Drag handle; wraps [child] in the list's drag listener when [index] set.
class BuilderDragHandle extends StatelessWidget {
  const BuilderDragHandle({super.key, required this.index});

  final int? index;

  @override
  Widget build(BuildContext context) {
    const icon = Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: BuilderIcon(
        OutlinedSvgAssets.bars2,
        size: AppBuilderTokens.handleSize,
      ),
    );
    final i = index;
    if (i == null) return const ExcludeSemantics(child: icon);
    return Semantics(
      label: WorkoutBuilderStrings.dragToReorder,
      child: ReorderableDragStartListener(index: i, child: icon),
    );
  }
}

/// Superset tag box (`A1`, `A2`).
class BuilderTag extends StatelessWidget {
  const BuilderTag({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    width: AppBuilderTokens.tagSize,
    height: AppBuilderTokens.tagSize,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.semanticColors.irisSoft,
      borderRadius: BorderRadius.circular(AppBuilderTokens.tagRadius),
    ),
    child: Text(
      label,
      style: AppTextStyles.labelSm.copyWith(
        fontWeight: FontWeight.w700,
        color: context.semanticColors.iris,
      ),
    ),
  );
}

/// One exercise: collapsed summary row, or the open card with its set grid.
class BuilderExerciseCard extends StatelessWidget {
  const BuilderExerciseCard({
    super.key,
    required this.exercise,
    required this.expanded,
    required this.actions,
    this.dragIndex,
    this.tag,
    this.nextTag,
    this.memberIndex,
    this.memberCount,
  });

  final WorkoutBuilderExerciseDraft exercise;
  final bool expanded;
  final BuilderExerciseActions actions;
  final int? dragIndex;

  /// Superset position, e.g. `A1`; null for a standalone exercise.
  final String? tag;
  final String? nextTag;
  final int? memberIndex;
  final int? memberCount;

  bool get _inSuperset => tag != null;

  @override
  Widget build(BuildContext context) =>
      expanded ? _OpenCard(card: this) : _CollapsedCard(card: this);
}

class _CollapsedCard extends StatelessWidget {
  const _CollapsedCard({required this.card});

  final BuilderExerciseCard card;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final e = card.exercise;
    final inSuperset = card._inSuperset;
    final radius = BorderRadius.circular(
      inSuperset ? AppBuilderTokens.memberRadius : AppBuilderTokens.rowRadius,
    );
    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: inSuperset
            ? BorderSide.none
            : BorderSide(color: context.semanticColors.line),
      ),
      child: InkWell(
        key: ValueKey('builder_exercise_${e.id}'),
        borderRadius: radius,
        onTap: () => card.actions.expand(e.id),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: inSuperset
                ? AppSpacing.compact
                : AppBuilderTokens.rowHorizontal,
            vertical: inSuperset
                ? AppSpacing.compact
                : AppBuilderTokens.rowVertical,
          ),
          child: Row(
            children: [
              if (!inSuperset) ...[
                BuilderDragHandle(index: card.dragIndex),
                const SizedBox(width: AppBuilderTokens.iconGap),
              ] else ...[
                BuilderTag(label: card.tag!),
                const SizedBox(width: AppSpacing.compact),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.exercise.name,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    AppWhiteSpace.hXxs,
                    Text(
                      inSuperset
                          ? BuilderExerciseSummary.member(e, card.nextTag)
                          : BuilderExerciseSummary.collapsed(e),
                      key: ValueKey('builder_summary_${e.id}'),
                      style: AppTextStyles.labelSm.copyWith(
                        fontWeight: FontWeight.w400,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const BuilderIcon(OutlinedSvgAssets.chevronDown),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenCard extends StatelessWidget {
  const _OpenCard({required this.card});

  final BuilderExerciseCard card;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final e = card.exercise;
    final actions = card.actions;
    return Container(
      key: ValueKey('builder_open_${e.id}'),
      padding: const EdgeInsets.all(AppBuilderTokens.cardPadding),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppBuilderTokens.openRadius),
        border: Border.all(
          color: context.semanticColors.blueText,
          width: AppBuilderTokens.openBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (card._inSuperset)
                BuilderTag(label: card.tag!)
              else
                BuilderDragHandle(index: card.dragIndex),
              const SizedBox(width: AppBuilderTokens.iconGap),
              Expanded(
                child: Semantics(
                  button: true,
                  hint: WorkoutBuilderStrings.collapse,
                  child: GestureDetector(
                    onTap: actions.collapse,
                    child: Text(
                      e.exercise.name,
                      style: AppTextStyles.bodyLg.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              _ExerciseMenu(card: card),
              _SmallRoundButton(
                key: ValueKey('builder_remove_${e.id}'),
                asset: OutlinedSvgAssets.xMark,
                tooltip: AppStrings.removeExercise,
                onPressed: () => actions.remove(e.id),
              ),
            ],
          ),
          const SizedBox(height: AppBuilderTokens.cardGap),
          Consumer(
            builder: (context, ref, _) => BuilderSetGrid(
              sets: e.sets,
              loggingType: ExerciseLoggingType.fromDbWithDefault(
                e.exercise.loggingType,
              ),
              unit:
                  ref
                      .watch(AnalyticsViewProviders.unitsProvider)
                      .asData
                      ?.value ??
                  PreferredUnit.metric,
              onUpdate: (set) => actions.updateSet(e.id, set),
              onRemove: (set) => actions.removeSet(e.id, set.id),
              onArrange: (set, arrangement) =>
                  actions.arrangeSet(e.id, set.id, arrangement),
              onAdd: () => actions.addSet(e.id),
              onRest: () => actions.pickRest(e),
            ),
          ),
          const SizedBox(height: AppBuilderTokens.cardGap),
          _NotesField(
            key: ValueKey('builder_notes_${e.id}'),
            notes: e.notes,
            onChanged: (value) =>
                actions.updateNotes(e.id, value.trim().isEmpty ? null : value),
          ),
        ],
      ),
    );
  }
}

class _ExerciseMenu extends StatelessWidget {
  const _ExerciseMenu({required this.card});

  final BuilderExerciseCard card;

  @override
  Widget build(BuildContext context) {
    final e = card.exercise;
    final index = card.memberIndex;
    final count = card.memberCount;
    final entries = <(String, VoidCallback)>[
      (AppStrings.duplicateExercise, () => card.actions.duplicate(e.id)),
      if (card._inSuperset && index != null && index > 0)
        (
          WorkoutBuilderStrings.moveUp,
          () => card.actions.moveInSuperset(e.id, index - 1),
        ),
      if (card._inSuperset &&
          index != null &&
          count != null &&
          index < count - 1)
        (
          WorkoutBuilderStrings.moveDown,
          () => card.actions.moveInSuperset(e.id, index + 1),
        ),
      if (card._inSuperset)
        (
          AppStrings.removeFromSuperset,
          () => card.actions.removeFromSuperset(e.id),
        ),
    ];
    return PopupMenuButton<int>(
      key: ValueKey('builder_menu_${e.id}'),
      tooltip: WorkoutBuilderStrings.exerciseOptions,
      onSelected: (i) => entries[i].$2(),
      itemBuilder: (_) => [
        for (var i = 0; i < entries.length; i++)
          PopupMenuItem(
            value: i,
            child: Text(
              entries[i].$1,
              style: AppTextStyles.bodyMd.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
      ],
      child: const SizedBox.square(
        dimension: AppSizing.minTouchTarget,
        child: Center(child: BuilderIcon(OutlinedSvgAssets.ellipsisHorizontal)),
      ),
    );
  }
}

class _SmallRoundButton extends StatelessWidget {
  const _SmallRoundButton({
    super.key,
    required this.asset,
    required this.tooltip,
    required this.onPressed,
  });

  final String asset;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      fixedSize: const Size.square(AppBuilderTokens.stepperButton),
      minimumSize: const Size.square(AppBuilderTokens.stepperButton),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
    icon: BuilderIcon(asset, color: context.colorScheme.onSurface),
  );
}

class _NotesField extends StatefulWidget {
  const _NotesField({super.key, required this.notes, required this.onChanged});

  final String? notes;
  final ValueChanged<String> onChanged;

  @override
  State<_NotesField> createState() => _NotesFieldState();
}

class _NotesFieldState extends State<_NotesField> {
  late final _controller = TextEditingController(text: widget.notes ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppBuilderTokens.gridButtonRadius),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      minLines: 1,
      maxLines: 4,
      textCapitalization: TextCapitalization.sentences,
      style: AppTextStyles.bodySm.copyWith(color: cs.onSurface),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: context.semanticColors.surface2,
        labelText: AppStrings.notes,
        hintText: AppStrings.coachNotesHint,
        labelStyle: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
        hintStyle: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.controlGap,
          vertical: AppSpacing.compact,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: context.semanticColors.blueText),
        ),
      ),
    );
  }
}

/// Iris superset box: header with Unlink, then its member cards.
class BuilderSupersetGroup extends StatelessWidget {
  const BuilderSupersetGroup({
    super.key,
    required this.letter,
    required this.members,
    required this.settings,
    required this.expandedId,
    required this.actions,
    required this.onUnlink,
    this.dragIndex,
  });

  final String letter;
  final List<WorkoutBuilderExerciseDraft> members;
  final SupersetSettings settings;
  final String? expandedId;
  final BuilderExerciseActions actions;
  final VoidCallback onUnlink;
  final int? dragIndex;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      padding: const EdgeInsets.all(AppBuilderTokens.groupPadding),
      decoration: BoxDecoration(
        color: semantic.irisSoft,
        borderRadius: BorderRadius.circular(AppBuilderTokens.groupRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: AppSpacing.xs),
              BuilderDragHandle(index: dragIndex),
              const SizedBox(width: AppSpacing.snug),
              BuilderIcon(OutlinedSvgAssets.link, color: semantic.iris),
              const SizedBox(width: AppSpacing.snug),
              Expanded(
                child: Text(
                  WorkoutBuilderStrings.supersetHeader(
                    letter,
                    settings.rounds,
                    settings.restAfterRoundSeconds,
                    members.length,
                  ),
                  key: ValueKey('builder_superset_header_$letter'),
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: semantic.iris,
                  ),
                ),
              ),
              TextButton(
                key: ValueKey('builder_unlink_$letter'),
                onPressed: onUnlink,
                style: TextButton.styleFrom(
                  foregroundColor: semantic.iris,
                  minimumSize: const Size(
                    AppSizing.minTouchTarget,
                    AppSizing.minTouchTarget,
                  ),
                  textStyle: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    inherit: false,
                  ),
                ),
                child: Semantics(
                  label:
                      '${WorkoutBuilderStrings.unlink} ${WorkoutBuilderStrings.supersetName(letter)}',
                  excludeSemantics: true,
                  child: const Text(WorkoutBuilderStrings.unlink),
                ),
              ),
            ],
          ),
          for (var i = 0; i < members.length; i++) ...[
            const SizedBox(height: AppBuilderTokens.groupGap),
            BuilderExerciseCard(
              key: ValueKey('builder_member_${members[i].id}'),
              exercise: members[i],
              expanded: members[i].id == expandedId,
              actions: actions,
              tag: '$letter${i + 1}',
              nextTag: i < members.length - 1 ? '$letter${i + 2}' : null,
              memberIndex: i,
              memberCount: members.length,
            ),
          ],
        ],
      ),
    );
  }
}
