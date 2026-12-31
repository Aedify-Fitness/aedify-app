import 'package:aedify/features/workout_builder/domain/set_arrangement.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_controller.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/domain/superset_settings.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_exercise_draft.dart';
import 'package:aedify/features/workout_builder/presentation/make_superset_screen.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_exercise_cards.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_sheets.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/discard_changes_dialog.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/workout_builder_error_banner.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// v2 workout builder (design `WorkoutBuilder`): name, workout settings,
/// collapsible exercise cards, superset boxes, Add exercise / Make superset.
class WorkoutBuilderScreen extends ConsumerWidget {
  const WorkoutBuilderScreen.create({super.key})
    : mode = WorkoutBuilderMode.create,
      savedWorkoutId = null;

  const WorkoutBuilderScreen.programmeTemplate({super.key})
    : mode = WorkoutBuilderMode.programmeTemplate,
      savedWorkoutId = null;

  const WorkoutBuilderScreen.edit({super.key, required this.savedWorkoutId})
    : mode = WorkoutBuilderMode.edit;

  final WorkoutBuilderMode mode;
  final String? savedWorkoutId;

  ({WorkoutBuilderMode mode, String? savedWorkoutId}) get _key =>
      (mode: mode, savedWorkoutId: savedWorkoutId);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(
      AppProviders.workoutBuilderControllerProvider(_key),
    );
    final dirty = controller.asData?.value.isDirty == true;

    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showDiscardDialog(context, ref);
      },
      child: Scaffold(
        backgroundColor: context.colorScheme.surface,
        body: SafeArea(
          bottom: false,
          child: controller.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Padding(
              padding: const EdgeInsets.all(AppBuilderTokens.pagePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppPageHeader(title: _title(mode)),
                  WorkoutBuilderErrorBanner(
                    message: AppStrings.workoutLoadFailed,
                    onRetry: () => ref.invalidate(
                      AppProviders.workoutBuilderControllerProvider(_key),
                    ),
                  ),
                ],
              ),
            ),
            data: (state) => _WorkoutBuilderBody(
              state: state,
              builderKey: _key,
              onBack: () => dirty
                  ? _showDiscardDialog(context, ref)
                  : AppPageHeader.goBack(context),
            ),
          ),
        ),
      ),
    );
  }

  static String _title(WorkoutBuilderMode mode) => switch (mode) {
    WorkoutBuilderMode.create => WorkoutBuilderStrings.newWorkout,
    WorkoutBuilderMode.edit => AppStrings.editWorkout,
    WorkoutBuilderMode.programmeTemplate => WorkoutBuilderStrings.newTemplate,
  };

  void _showDiscardDialog(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => DiscardChangesDialog(
        onDiscard: () async {
          await ref
              .read(
                AppProviders.workoutBuilderControllerProvider(_key).notifier,
              )
              .discardChanges();
          // Let PopScope see the clean draft before leaving.
          await WidgetsBinding.instance.endOfFrame;
          if (context.mounted) AppPageHeader.goBack(context);
        },
      ),
    );
  }
}

class _WorkoutBuilderBody extends ConsumerStatefulWidget {
  const _WorkoutBuilderBody({
    required this.state,
    required this.builderKey,
    required this.onBack,
  });

  final WorkoutBuilderState state;
  final ({WorkoutBuilderMode mode, String? savedWorkoutId}) builderKey;
  final VoidCallback onBack;

  @override
  ConsumerState<_WorkoutBuilderBody> createState() =>
      _WorkoutBuilderBodyState();
}

class _WorkoutBuilderBodyState extends ConsumerState<_WorkoutBuilderBody>
    implements BuilderExerciseActions {
  late final TextEditingController _nameController;
  String? _expandedId;

  WorkoutBuilderMode get _mode => widget.builderKey.mode;

  WorkoutBuilderController get _notifier => ref.read(
    AppProviders.workoutBuilderControllerProvider(widget.builderKey).notifier,
  );

  List<WorkoutBuilderExerciseDraft> get _exercises =>
      widget.state.draft.exercises;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.state.draft.name);
    _expandedId = _exercises.isEmpty ? null : _exercises.first.id;
  }

  @override
  void didUpdateWidget(_WorkoutBuilderBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    final name = widget.state.draft.name;
    if (name != oldWidget.state.draft.name && name != _nameController.text) {
      _nameController.text = name;
    }
    final ids = {for (final e in _exercises) e.id};
    final oldIds = {for (final e in oldWidget.state.draft.exercises) e.id};
    final added = [
      for (final e in _exercises)
        if (!oldIds.contains(e.id)) e.id,
    ];
    if (added.isNotEmpty) {
      _expandedId = added.last;
    } else if (_expandedId != null && !ids.contains(_expandedId)) {
      _expandedId = null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // BuilderExerciseActions

  @override
  void expand(String exerciseId) => setState(() => _expandedId = exerciseId);

  @override
  void collapse() => setState(() => _expandedId = null);

  @override
  void remove(String exerciseId) => _notifier.removeExercise(exerciseId);

  @override
  void duplicate(String exerciseId) => _notifier.duplicateExercise(exerciseId);

  @override
  void removeFromSuperset(String exerciseId) =>
      _notifier.removeExerciseFromSuperset(exerciseId);

  @override
  void moveInSuperset(String exerciseId, int newOrder) => _notifier
      .reorderWithinSuperset(exerciseDraftId: exerciseId, newOrder: newOrder);

  @override
  void addSet(String exerciseId) => _notifier.addSet(exerciseId);

  @override
  void updateSet(String exerciseId, SetPrescriptionDraft set) => _notifier
      .updateSet(exerciseDraftId: exerciseId, setId: set.id, prescription: set);

  @override
  void removeSet(String exerciseId, String setId) =>
      _notifier.removeSet(exerciseDraftId: exerciseId, setId: setId);

  @override
  void arrangeSet(
    String exerciseId,
    String setId,
    SetArrangement arrangement,
  ) => _notifier.arrangeSet(
    exerciseDraftId: exerciseId,
    setId: setId,
    arrangement: arrangement,
  );

  @override
  Future<void> pickRest(WorkoutBuilderExerciseDraft exercise) async {
    final rests = exercise.sets.map((s) => s.restSeconds).toSet();
    final picked = await RestPickerSheet.show(
      context,
      title: WorkoutBuilderStrings.restTitle,
      subtitle: WorkoutBuilderStrings.restSubtitle,
      selected: rests.length == 1 ? rests.single : null,
    );
    if (picked != null) await _notifier.setRestForAllSets(exercise.id, picked);
  }

  @override
  void updateNotes(String exerciseId, String? notes) =>
      _notifier.updateExerciseNotes(exerciseId, notes);

  // Page actions

  void _openSettings() {
    final draft = widget.state.draft;
    WorkoutSettingsSheet.show(
      context,
      focus: draft.goalTags.isEmpty ? '' : draft.goalTags.first,
      restBetweenSeconds: draft.restBetweenExercisesSeconds,
      onFocusChanged: (value) =>
          _notifier.updateGoalTags(value.trim().isEmpty ? [] : [value]),
      onRestChanged: _notifier.updateRestBetweenExercises,
    );
  }

  void _showAddExerciseSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => AddExerciseBottomSheet(
        onSelectExercises: (exercises) {
          for (final exercise in exercises) {
            _notifier.addExercise(exercise);
          }
        },
      ),
    );
  }

  void _openMakeSuperset() {
    context.pushNamed(AppRoutes.makeSuperset().name, extra: widget.builderKey);
  }

  Future<void> _saveWorkout() async {
    final ctx = context;
    final completedDraft = await _notifier.saveWorkout();
    final state = ref
        .read(AppProviders.workoutBuilderControllerProvider(widget.builderKey))
        .asData
        ?.value;
    if (state == null || !ctx.mounted) return;
    final messenger = ScaffoldMessenger.of(ctx);
    if (state.hasValidationErrors) {
      messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.invalidWorkout)),
      );
    } else if (state.phase == WorkoutBuilderPhase.failure) {
      messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.workoutSaveFailed)),
      );
    } else if (_mode == WorkoutBuilderMode.programmeTemplate) {
      if (completedDraft == null) return;
      // Let PopScope observe the completed draft before returning it.
      await WidgetsBinding.instance.endOfFrame;
      if (ctx.mounted) ctx.pop(completedDraft);
    } else {
      ref.invalidate(AppProviders.savedWorkoutLibraryControllerProvider);
      messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.workoutSaved)),
      );
      if (ctx.mounted) ctx.pop();
    }
  }

  bool get _canSave {
    final state = widget.state;
    return !state.isSaving &&
        state.isDirty &&
        state.draft.name.trim().isNotEmpty &&
        state.draft.exercises.isNotEmpty;
  }

  bool get _canMakeSuperset =>
      _exercises.where((e) => e.supersetGroupId == null).length >= 2;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final cs = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppBuilderTokens.pagePadding,
            right: AppBuilderTokens.pagePadding,
            top: AppSpacing.sm,
          ),
          child: AppPageHeader(
            key: const ValueKey('workout_builder_header'),
            title: WorkoutBuilderScreen._title(_mode),
            onBack: widget.onBack,
            trailing: _SavePill(
              label: _mode == WorkoutBuilderMode.programmeTemplate
                  ? AppStrings.saveTemplate
                  : AppStrings.save,
              onPressed: _canSave ? _saveWorkout : null,
            ),
          ),
        ),
        if (state.phase == WorkoutBuilderPhase.failure &&
            state.errorMessage != null)
          WorkoutBuilderErrorBanner(
            message: state.errorMessage!,
            onRetry: state.errorCode == AppErrorCodes.saveFailed
                ? _saveWorkout
                : null,
          ),
        if (state.hasValidationErrors)
          const WorkoutBuilderErrorBanner(message: AppStrings.invalidWorkout),
        Expanded(
          child: CustomScrollView(
            key: const ValueKey('workout_builder_scroll'),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(AppBuilderTokens.pagePadding),
                sliver: SliverList.list(
                  children: [
                    if (_mode == WorkoutBuilderMode.programmeTemplate) ...[
                      Text(
                        AppStrings.programmeTemplateBuilderHint,
                        style: AppTextStyles.bodySm.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppBuilderTokens.sectionGap),
                    ],
                    _NameField(
                      controller: _nameController,
                      onChanged: _notifier.renameWorkout,
                    ),
                    const SizedBox(height: AppSpacing.controlGap),
                    _SettingsRow(
                      draftFocus: state.draft.goalTags.isEmpty
                          ? null
                          : state.draft.goalTags.first,
                      restBetween: state.draft.restBetweenExercisesSeconds,
                      onTap: _openSettings,
                    ),
                  ],
                ),
              ),
              if (_exercises.isEmpty)
                const SliverToBoxAdapter(child: _EmptyExercises())
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppBuilderTokens.pagePadding,
                  ),
                  sliver: _ExerciseList(
                    exercises: _exercises,
                    expandedId: _expandedId,
                    actions: this,
                    onReorder: _notifier.reorderExercises,
                    onUnlink: _notifier.deleteSupersetGroup,
                  ),
                ),
              SliverPadding(
                padding: EdgeInsets.only(
                  left: AppBuilderTokens.pagePadding,
                  right: AppBuilderTokens.pagePadding,
                  top: AppSpacing.sm,
                  bottom:
                      AppBuilderTokens.pagePadding +
                      MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverToBoxAdapter(
                  child: _BottomActions(
                    onAddExercise: _showAddExerciseSheet,
                    onMakeSuperset: _canMakeSuperset ? _openMakeSuperset : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SavePill extends StatelessWidget {
  const _SavePill({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    key: const ValueKey('workout_builder_save'),
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: context.colorScheme.primary,
      foregroundColor: context.colorScheme.onPrimary,
      minimumSize: const Size(
        AppSizing.minTouchTarget,
        AppSizing.minTouchTarget,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppBuilderTokens.saveHorizontal,
      ),
      shape: const StadiumBorder(),
      textStyle: AppTextStyles.bodyMd.copyWith(
        fontWeight: FontWeight.w600,
        inherit: false,
      ),
    ),
    child: Text(label),
  );
}

class _NameField extends StatelessWidget {
  const _NameField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppBuilderTokens.fieldRadius),
      borderSide: BorderSide(color: context.semanticColors.line),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.workoutName,
          style: AppTextStyles.bodySm.copyWith(
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: AppBuilderTokens.labelGap),
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppBuilderTokens.fieldHeight,
          ),
          child: TextField(
            key: const ValueKey('workout_builder_name'),
            controller: controller,
            onChanged: onChanged,
            textCapitalization: TextCapitalization.words,
            style: AppTextStyles.bodyLg.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: cs.surfaceContainerLowest,
              hintText: AppStrings.workoutNameHint,
              hintStyle: AppTextStyles.bodyLg.copyWith(
                color: cs.onSurfaceVariant,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.roomy,
              ),
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: BorderSide(
                  color: context.semanticColors.blueText,
                  width: AppBuilderTokens.openBorder,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.draftFocus,
    required this.restBetween,
    required this.onTap,
  });

  final String? draftFocus;
  final int? restBetween;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final parts = [
      if (draftFocus != null && draftFocus!.trim().isNotEmpty) draftFocus!,
      if (restBetween != null)
        '${WorkoutBuilderStrings.clock(restBetween!)} ${AppStrings.rest.toLowerCase()}',
    ];
    final radius = BorderRadius.circular(AppBuilderTokens.fieldRadius);
    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: context.semanticColors.line),
      ),
      child: InkWell(
        key: const ValueKey('workout_builder_settings'),
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppBuilderTokens.fieldHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.compact,
            ),
            child: Row(
              children: [
                BuilderIcon(
                  OutlinedSvgAssets.adjustmentsHorizontal,
                  color: cs.onSurface,
                ),
                const SizedBox(width: AppSpacing.controlGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        WorkoutBuilderStrings.workoutSettings,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      Text(
                        parts.isEmpty
                            ? WorkoutBuilderStrings.workoutSettingsHint
                            : parts.join(' · '),
                        style: AppTextStyles.labelSm.copyWith(
                          fontWeight: FontWeight.w400,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const BuilderIcon(OutlinedSvgAssets.chevronRight),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyExercises extends StatelessWidget {
  const _EmptyExercises();

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppBuilderTokens.pagePadding,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          Text(
            AppStrings.noExercisesInWorkout,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
          AppWhiteSpace.hXs,
          Text(
            AppStrings.addExercisesToGetStarted,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// One reorderable item: a standalone exercise or a whole superset.
class _ListItem {
  const _ListItem({required this.firstIndex, required this.members});

  final int firstIndex;
  final List<WorkoutBuilderExerciseDraft> members;

  String? get groupId => members.first.supersetGroupId;
  String get key =>
      groupId == null ? 'exercise_${members.first.id}' : 'superset_$groupId';
}

class _ExerciseList extends StatelessWidget {
  const _ExerciseList({
    required this.exercises,
    required this.expandedId,
    required this.actions,
    required this.onReorder,
    required this.onUnlink,
  });

  final List<WorkoutBuilderExerciseDraft> exercises;
  final String? expandedId;
  final BuilderExerciseActions actions;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<String> onUnlink;

  List<_ListItem> _items() {
    final items = <_ListItem>[];
    final seen = <String>{};
    for (var i = 0; i < exercises.length; i++) {
      final e = exercises[i];
      final group = e.supersetGroupId;
      if (group == null) {
        items.add(_ListItem(firstIndex: i, members: [e]));
      } else if (seen.add(group)) {
        final members =
            exercises.where((x) => x.supersetGroupId == group).toList()..sort(
              (a, b) => (a.supersetOrder ?? 0).compareTo(b.supersetOrder ?? 0),
            );
        items.add(_ListItem(firstIndex: i, members: members));
      }
    }
    return items;
  }

  /// Moves a whole item (one exercise or every member of a superset) so it
  /// lands at display position [to], one controller reorder per exercise.
  void _move(List<_ListItem> items, int from, int to) {
    final item = items[from];
    final count = item.members.length;
    final oldFirst = item.firstIndex;
    int newFirst;
    if (to >= items.length) {
      newFirst = exercises.length - count;
    } else if (to > from) {
      final target = items[to - 1];
      newFirst = target.firstIndex + target.members.length - count;
    } else {
      newFirst = items[to].firstIndex;
    }
    if (newFirst == oldFirst) return;
    if (newFirst > oldFirst) {
      for (var k = count - 1; k >= 0; k--) {
        onReorder(oldFirst + k, newFirst + k);
      }
    } else {
      for (var k = 0; k < count; k++) {
        onReorder(oldFirst + k, newFirst + k);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items();
    final letters = SupersetLetters.of(exercises);
    return SliverReorderableList(
      itemCount: items.length,
      onReorderItem: (from, to) => _move(items, from, to > from ? to + 1 : to),
      proxyDecorator: (child, index, animation) =>
          Material(color: Colors.transparent, child: child),
      itemBuilder: (context, index) {
        final item = items[index];
        final group = item.groupId;
        final Widget child = group == null
            ? BuilderExerciseCard(
                exercise: item.members.first,
                expanded: item.members.first.id == expandedId,
                actions: actions,
                dragIndex: index,
              )
            : BuilderSupersetGroup(
                letter: letters[group]!,
                members: item.members,
                settings: SupersetSettings.fromMembers(item.members),
                expandedId: expandedId,
                actions: actions,
                dragIndex: index,
                onUnlink: () => onUnlink(group),
              );
        return Padding(
          key: ValueKey(item.key),
          padding: const EdgeInsets.only(bottom: AppSpacing.compact),
          child: child,
        );
      },
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.onAddExercise,
    required this.onMakeSuperset,
  });

  final VoidCallback onAddExercise;
  final VoidCallback? onMakeSuperset;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    ButtonStyle style({required bool primary}) => FilledButton.styleFrom(
      backgroundColor: primary ? cs.onSurface : context.semanticColors.surface2,
      foregroundColor: primary ? cs.surface : cs.onSurface,
      minimumSize: const Size.fromHeight(AppBuilderTokens.footerHeight),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppBuilderTokens.memberRadius),
      ),
      textStyle: AppTextStyles.bodyMd.copyWith(
        fontWeight: FontWeight.w600,
        inherit: false,
      ),
    );
    return Row(
      children: [
        Expanded(
          child: FilledButton(
            key: const ValueKey('workout_builder_add_exercise'),
            style: style(primary: true),
            onPressed: onAddExercise,
            child: Semantics(
              label: AppStrings.addExercise,
              excludeSemantics: true,
              child: const Text(
                WorkoutBuilderStrings.addExercise,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppBuilderTokens.footerGap),
        Expanded(
          child: FilledButton(
            key: const ValueKey('workout_builder_make_superset'),
            style: style(primary: false),
            onPressed: onMakeSuperset,
            child: const Text(
              WorkoutBuilderStrings.makeSuperset,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
