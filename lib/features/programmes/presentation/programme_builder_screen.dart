import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_schedule_sheets.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:aedify/features/programmes/application/programme_review_summary.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_builder_review.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_workout_scope_selector.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_builder_back_gesture.dart';
import 'package:aedify/features/programmes/domain/programme_training_block_draft.dart';
import 'package:aedify/features/programmes/domain/programme_workout_repetition.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_builder_training_blocks.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_draft.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/application/programme_builder_controller.dart';
import 'package:aedify/features/programmes/application/programme_builder_mode.dart';
import 'package:aedify/features/programmes/application/programme_builder_phase.dart';
import 'package:aedify/features/programmes/application/programme_builder_state.dart';
import 'package:aedify/features/programmes/application/programme_builder_step_validator.dart';
import 'package:aedify/features/programmes/application/saved_workout_to_template_converter.dart';
import 'package:aedify/features/programmes/domain/programme_builder_template_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_validation_error.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_builder_details_page.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_builder_schedule.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_builder_workouts.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_builder_error_banner.dart';
import 'package:aedify/features/programmes/presentation/widgets/discard_programme_changes_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/active_programme_warning_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/publish_programme_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/template_reassignment_bottom_sheet.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_superset_editor_sheet.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_colors.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';

/// A week (1-based) and day (0 = Monday) to open the builder at.
typedef ProgrammeBuilderFocus = ({int weekNumber, int dayIndex});

class ProgrammeBuilderScreen extends ConsumerWidget {
  const ProgrammeBuilderScreen._({
    required this.mode,
    this.programmeId,
    this.focus,
  });

  factory ProgrammeBuilderScreen.create() {
    return const ProgrammeBuilderScreen._(mode: ProgrammeBuilderMode.create);
  }

  /// [focus] opens Define workouts at that week and day.
  factory ProgrammeBuilderScreen.edit({
    required String programmeId,
    ProgrammeBuilderFocus? focus,
  }) {
    return ProgrammeBuilderScreen._(
      mode: ProgrammeBuilderMode.edit,
      programmeId: programmeId,
      focus: focus,
    );
  }

  factory ProgrammeBuilderScreen.duplicate({required String programmeId}) {
    return ProgrammeBuilderScreen._(
      mode: ProgrammeBuilderMode.duplicate,
      programmeId: programmeId,
    );
  }

  final ProgrammeBuilderMode mode;
  final String? programmeId;
  final ProgrammeBuilderFocus? focus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = AppProviders.programmeBuilderControllerProvider((
      mode: mode,
      programmeId: programmeId,
    ));
    final stateAsync = ref.watch(provider);

    return stateAsync.when(
      loading: () => _BuilderScaffold(
        mode: mode,
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => _BuilderScaffold(
        mode: mode,
        child: _ErrorStateView(provider: provider),
      ),
      data: (state) => _ProgrammeBuilderBody(
        mode: mode,
        state: state,
        provider: provider,
        focus: focus,
      ),
    );
  }
}

class _ProgrammeBuilderBody extends ConsumerStatefulWidget {
  const _ProgrammeBuilderBody({
    required this.mode,
    required this.state,
    required this.provider,
    this.focus,
  });

  final ProgrammeBuilderMode mode;
  final ProgrammeBuilderFocus? focus;
  final ProgrammeBuilderState state;
  final AsyncNotifierProvider<ProgrammeBuilderController, ProgrammeBuilderState>
  provider;

  @override
  ConsumerState<_ProgrammeBuilderBody> createState() =>
      _ProgrammeBuilderBodyState();
}

class _ProgrammeBuilderBodyState extends ConsumerState<_ProgrammeBuilderBody> {
  late TextEditingController _nameController;
  bool _allowPop = false;
  bool _exitPending = false;
  bool _lastSaveWasDraft = false;
  late ProgrammeReviewSummary _reviewSummary;
  int _step = 0;
  bool _showDetailsErrors = false;
  final ScrollController _scrollController = ScrollController();
  int _weekIndex = 0;
  Set<int> _repeatedSlotIndices = {};
  ({String templateId, String exerciseId, int revision})? _workoutSelection;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _reviewSummary = ProgrammeReviewSummary.fromDraft(widget.state.draft);
    _repeatedSlotIndices = ProgrammeWorkoutRepetition.repeatedSlots(
      widget.state.draft,
      _weekIndex,
    );
    _nameController = TextEditingController(text: widget.state.draft.name);
    _descriptionController = TextEditingController(
      text: widget.state.draft.description ?? '',
    );
    final focus = widget.focus;
    if (focus != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openAt(focus);
      });
    }
    if (widget.mode == ProgrammeBuilderMode.edit && widget.state.draft.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _warnActiveProgramme();
      });
    }
  }

  @override
  void didUpdateWidget(_ProgrammeBuilderBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_step == 4 && !identical(oldWidget.state.draft, widget.state.draft)) {
      _reviewSummary = ProgrammeReviewSummary.fromDraft(widget.state.draft);
    }
    if (_nameController.text != widget.state.draft.name) {
      _nameController.text = widget.state.draft.name;
    }
    if (_descriptionController.text != (widget.state.draft.description ?? '')) {
      _descriptionController.text = widget.state.draft.description ?? '';
    }
    final weekCount = widget.state.draft.weeks?.length ?? 0;
    if (_weekIndex >= weekCount) {
      _weekIndex = weekCount == 0 ? 0 : weekCount - 1;
    }
    if ((_step == 2 || _step == 3) &&
        !identical(oldWidget.state.draft, widget.state.draft)) {
      _repeatedSlotIndices = ProgrammeWorkoutRepetition.repeatedSlots(
        widget.state.draft,
        _weekIndex,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Editing the active programme: Cancel leaves the builder.
  Future<void> _warnActiveProgramme() async {
    final keepEditing = await showDialog<bool>(
      context: context,
      builder: (_) => const ActiveProgrammeWarningDialog(),
    );
    if (keepEditing == false && mounted) context.pop();
  }

  ProgrammeBuilderController get _controller =>
      ref.read(widget.provider.notifier);

  Future<void> _requestExit() async {
    if (_exitPending || widget.state.isSaving) return;
    final current = ref.read(widget.provider).asData?.value;
    if (!(current?.isDirty ?? widget.state.isDirty)) {
      context.pop();
      return;
    }

    _exitPending = true;
    bool? discard;
    try {
      discard = await showDialog<bool>(
        context: context,
        builder: (_) => DiscardProgrammeChangesDialog(
          isNew: widget.mode != ProgrammeBuilderMode.edit,
        ),
      );
    } finally {
      _exitPending = false;
    }
    if (discard != true || !mounted) return;

    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop();
    });
  }

  void _goBack() {
    if (widget.state.isSaving) return;
    if (_step > 0) {
      _selectStep(_step - 1);
    } else {
      _requestExit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final stepErrors = switch (_step) {
      1 => ProgrammeBuilderStepValidator.blocks(state.draft),
      2 => ProgrammeBuilderStepValidator.schedule(state.draft),
      3 => ProgrammeBuilderStepValidator.workouts(state.draft),
      _ => <ProgrammeBuilderValidationError>[],
    };
    return PopScope(
      canPop: _allowPop || (_step == 0 && !state.isDirty && !state.isSaving),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _goBack();
      },
      child: ProgrammeBuilderBackGesture(
        enabled: !state.isSaving,
        onBack: _goBack,
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          extendBody: false,
          backgroundColor: context.colorScheme.surface,
          bottomNavigationBar: ProgrammeFooter(
            backLabel: _step == 0
                ? ProgrammeBuilderStrings.cancel
                : ProgrammeBuilderStrings.back,
            onBack: state.isSaving ? null : _goBack,
            nextLabel: switch (_step) {
              0 => ProgrammeBuilderStrings.nextBlocks,
              1 => ProgrammeBuilderStrings.nextSchedule,
              2 => ProgrammeBuilderStrings.nextWorkouts,
              3 => ProgrammeBuilderStrings.nextReview,
              _ => ProgrammeBuilderStrings.publish,
            },
            nextKey: ValueKey(
              _step == 4
                  ? 'programme_builder_publish'
                  : 'programme_builder_next',
            ),
            busy: _step == 4 && state.isSaving,
            onNext: state.isSaving
                ? null
                : _step == 4
                ? _publish
                : state.hasRequiredDetails && stepErrors.isEmpty
                ? () => _selectStep(_step + 1)
                : null,
          ),
          body: Builder(
            builder: (context) => SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppProgrammeV2Tokens.pagePadding,
                      right: AppProgrammeV2Tokens.pagePadding,
                      top: AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppPageHeader(
                          key: const ValueKey('programme_builder_header'),
                          title: ProgrammeBuilderHeaderTitle.of(widget.mode),
                          titleMaxLines: AppProgrammeV2Tokens.headerTitleLines,
                          onBack: state.isSaving ? () {} : _goBack,
                          trailing: ProgrammeHeaderPill(
                            key: const ValueKey('programme_save_draft'),
                            label: ProgrammeBuilderStrings.saveDraft,
                            onPressed: state.isSaving ? null : _saveDraft,
                          ),
                        ),
                        const SizedBox(height: AppProgrammeV2Tokens.gap),
                        ProgrammeStepBar(step: _step, onSelect: _selectStep),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => FocusScope.of(context).unfocus(),
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        key: ValueKey('programme_builder_scroll_$_step'),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.only(
                          left: AppProgrammeV2Tokens.pagePadding,
                          right: AppProgrammeV2Tokens.pagePadding,
                          top: AppSpacing.sm,
                          bottom: AppSpacing.xl,
                        ),
                        child: Center(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (state.errorMessage != null) ...[
                                ProgrammeBuilderErrorBanner(
                                  errorCode: state.errorCode,
                                  errorMessage: state.errorMessage!,
                                  onRetry: state.isDirty
                                      ? () => _saveProgramme(
                                          asDraft: _lastSaveWasDraft,
                                        )
                                      : () => ref.invalidate(widget.provider),
                                ),
                                AppWhiteSpace.hMd,
                              ],
                              if (state.hasValidationErrors) ...[
                                _ValidationBanner(
                                  errors: state.validationErrors,
                                ),
                                AppWhiteSpace.hMd,
                              ],
                              if (stepErrors.isNotEmpty) ...[
                                _ValidationBanner(errors: stepErrors),
                                AppWhiteSpace.hMd,
                              ],
                              AbsorbPointer(
                                absorbing: state.isSaving,
                                child: _stepContent(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepContent() {
    final state = widget.state;
    final weeks = state.draft.weeks ?? [];
    if (_step == 0) {
      return ProgrammeBuilderDetailsPage(
        draft: state.draft,
        nameController: _nameController,
        descriptionController: _descriptionController,
        nameError: _showDetailsErrors && state.draft.name.trim().isEmpty
            ? AppStrings.programmeNameRequired
            : null,
        goalsError:
            _showDetailsErrors && (state.draft.goalTags?.isEmpty ?? true)
            ? AppStrings.programmeGoalsRequired
            : null,
        onNameChanged: _controller.updateName,
        onDescriptionChanged: _controller.updateDescription,
        onGoalsChanged: _controller.setGoalTags,
        onDurationChanged: _setDuration,
        onEquipmentChanged: _controller.setEquipment,
      );
    }
    if (_step == 1) {
      return ProgrammeBuilderTrainingBlocks(
        blocks: state.draft.trainingBlocks,
        onAdd: _controller.addTrainingBlock,
        onUpdate: (id, {name, focus, progressionNotes}) =>
            _controller.updateTrainingBlock(
              id,
              name: name,
              focus: focus,
              progressionNotes: progressionNotes,
            ),
        onResize: _resizeTrainingBlock,
        onRemove: _removeTrainingBlock,
        onToggleTrainingDay: _toggleBlockTrainingDay,
      );
    }
    if (_step == 2) {
      return ProgrammeBuilderSchedule(
        weeks: weeks,
        weekIndex: _weekIndex,
        onWeekChanged: _selectWeek,
        onWeekCountChanged: _setDuration,
        onWeekOptions: _showWeekOptions,
        onDayTap: _showDaySheet,
      );
    }
    if (_step == 3) {
      return ProgrammeBuilderWorkouts(
        provider: widget.provider,
        blockLabel: ProgrammeTrainingBlockDraft.forWeek(
          state.draft.trainingBlocks,
          _weekIndex,
        )?.name,
        weekIndex: _weekIndex,
        onWeekChanged: _selectWeek,
        repeatedSlotIndices: _repeatedSlotIndices,
        selection: _workoutSelection,
        weeks: weeks,
        controller: _controller,
        enabled: !state.isSaving,
        onAssignTemplate: _showTemplateSheet,
        onRepeatTemplate: _canRepeatWeek(_weekIndex)
            ? _repeatAssignedWorkout
            : null,
        onAddExercises: _addTemplateExercises,
        onEditSuperset: _showSupersetSheet,
      );
    }

    return ProgrammeBuilderReview(draft: state.draft, summary: _reviewSummary);
  }

  /// Define workouts at [focus]'s week, with that day's workout selected.
  /// Stays on Details if the programme isn't complete enough to get there.
  void _openAt(ProgrammeBuilderFocus focus) {
    final weeks = widget.state.draft.weeks ?? const [];
    final weekIndex = focus.weekNumber - 1;
    if (weekIndex < 0 || weekIndex >= weeks.length) return;
    _weekIndex = weekIndex;
    _selectStep(3);
    if (_step != 3) return;
    final slots = weeks[weekIndex].slots ?? const [];
    final slotIndex = slots.indexWhere(
      (slot) => slot.scheduledDayIndex == focus.dayIndex,
    );
    if (slotIndex >= 0) _selectAssignedWorkout(weekIndex, slotIndex);
  }

  void _selectAssignedWorkout(int weekIndex, int slotIndex) {
    if (_step != 3 || !mounted) return;
    final template = ref
        .read(widget.provider)
        .asData
        ?.value
        .draft
        .weeks?[weekIndex]
        .slots?[slotIndex]
        .template;
    if (template == null) return;
    setState(() {
      _weekIndex = weekIndex;
      _repeatedSlotIndices = ProgrammeWorkoutRepetition.repeatedSlots(
        widget.state.draft,
        weekIndex,
      );
      _workoutSelection = (
        templateId: template.id,
        exerciseId: template.exercises.firstOrNull?.id ?? '',
        revision: (_workoutSelection?.revision ?? 0) + 1,
      );
    });
  }

  Future<void> _addTemplateExercises(String templateId) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddExerciseBottomSheet(
        onSelectExercises: (exercises) =>
            _controller.addTemplateExercises(templateId, exercises),
      ),
    );
  }

  bool _validateDetails() {
    final state = ref.read(widget.provider).asData?.value ?? widget.state;
    if (state.hasRequiredDetails) return true;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    setState(() {
      _step = 0;
      _showDetailsErrors = true;
    });
    return false;
  }

  void _selectStep(int step) {
    final state = ref.read(widget.provider).asData?.value ?? widget.state;
    if (state.isSaving) return;
    if (step > 0 && !_validateDetails()) return;
    if (step > _step && step > 1) {
      final blockErrors = ProgrammeBuilderStepValidator.blocks(state.draft);
      if (blockErrors.isNotEmpty) {
        _showIncompleteStep(1, blockErrors);
        return;
      }
      if (step > 2) {
        final scheduleErrors = ProgrammeBuilderStepValidator.schedule(
          state.draft,
        );
        if (scheduleErrors.isNotEmpty) {
          _showIncompleteStep(2, scheduleErrors);
          return;
        }
      }
      if (step > 3) {
        final workoutErrors = ProgrammeBuilderStepValidator.workouts(
          state.draft,
        );
        if (workoutErrors.isNotEmpty) {
          _showIncompleteStep(3, workoutErrors);
          return;
        }
      }
    }
    FocusScope.of(context).unfocus();
    if (step == 2 || step == 3) {
      _repeatedSlotIndices = ProgrammeWorkoutRepetition.repeatedSlots(
        state.draft,
        _weekIndex,
      );
    }
    if (step == 4) {
      _reviewSummary = ProgrammeReviewSummary.fromDraft(state.draft);
    }
    setState(() => _step = step);
  }

  void _showIncompleteStep(
    int step,
    List<ProgrammeBuilderValidationError> errors,
  ) {
    FocusScope.of(context).unfocus();
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    setState(() {
      _step = step;
      _weekIndex = errors.first.weekIndex ?? 0;
      if (step == 2 || step == 3) {
        _repeatedSlotIndices = ProgrammeWorkoutRepetition.repeatedSlots(
          widget.state.draft,
          _weekIndex,
        );
      }
    });
  }

  Future<void> _toggleBlockTrainingDay(
    ProgrammeTrainingBlockDraft block,
    TrainingDay day,
  ) async {
    final enabled = !block.trainingDays.contains(day);
    if (!enabled) {
      final draft = ref.read(widget.provider).requireValue.draft;
      final index = draft.trainingBlocks.indexWhere(
        (item) => item.id == block.id,
      );
      if (index < 0) return;
      final start = draft.trainingBlocks
          .take(index)
          .fold<int>(0, (sum, item) => sum + item.weekCount);
      final removesWorkouts = (draft.weeks ?? [])
          .skip(start)
          .take(block.weekCount)
          .any(
            (week) =>
                week.slots?.any(
                  (slot) =>
                      slot.scheduledDayIndex == day.index &&
                      slot.template != null,
                ) ??
                false,
          );
      if (removesWorkouts) {
        final confirmed = await AppDialog.confirm(
          context,
          icon: OutlinedSvgAssets.exclamationTriangle,
          tone: AppDialogTone.ember,
          destructive: true,
          title: AppStrings.removeBlockTrainingDay,
          message: AppStrings.removeBlockTrainingDayMessage(
            day.fullDisplayLabel,
          ),
          confirmLabel: DialogStrings.removeDay,
        );
        if (!confirmed || !mounted) return;
      }
    }
    if (mounted) _controller.setBlockTrainingDay(block.id, day, enabled);
  }

  Future<bool> _confirmBlockRemoval(
    ProgrammeTrainingBlockDraft block, {
    int remainingWeeks = 0,
  }) async {
    final draft = ref.read(widget.provider).requireValue.draft;
    final index = draft.trainingBlocks.indexWhere(
      (item) => item.id == block.id,
    );
    if (index < 0) return false;
    final start = draft.trainingBlocks
        .take(index)
        .fold<int>(0, (sum, item) => sum + item.weekCount);
    final affected = (draft.weeks ?? [])
        .skip(start + remainingWeeks)
        .take(block.weekCount - remainingWeeks);
    if (!affected.any((week) => week.slots?.isNotEmpty ?? false)) return true;
    final removing = remainingWeeks == 0;
    return AppDialog.confirm(
      context,
      icon: OutlinedSvgAssets.exclamationTriangle,
      tone: AppDialogTone.ember,
      destructive: true,
      title: removing
          ? AppStrings.removeTrainingBlock
          : AppStrings.shortenProgramme,
      message: removing
          ? AppStrings.removeTrainingBlockMessage
          : AppStrings.shortenProgrammeMessage,
      confirmLabel: removing
          ? DialogStrings.removeBlock
          : DialogStrings.shortenProgram,
    );
  }

  Future<void> _resizeTrainingBlock(
    ProgrammeTrainingBlockDraft block,
    int count,
  ) async {
    if (count < block.weekCount &&
        !await _confirmBlockRemoval(block, remainingWeeks: count)) {
      return;
    }
    if (mounted) _controller.updateTrainingBlock(block.id, weekCount: count);
  }

  Future<void> _removeTrainingBlock(ProgrammeTrainingBlockDraft block) async {
    if (await _confirmBlockRemoval(block) && mounted) {
      _controller.removeTrainingBlock(block.id);
    }
  }

  void _selectWeek(int index) => setState(() {
    _weekIndex = index;
    _repeatedSlotIndices = ProgrammeWorkoutRepetition.repeatedSlots(
      ref.read(widget.provider).asData?.value.draft ?? widget.state.draft,
      index,
    );
  });

  /// Sets the total weeks. Shrinking asks first when dropped weeks have
  /// workouts.
  Future<void> _setDuration(int weeks) async {
    final draft = ref.read(widget.provider).asData?.value.draft;
    final dropped = (draft?.weeks ?? const []).skip(weeks);
    if (dropped.any((week) => week.slots?.isNotEmpty ?? false)) {
      final confirmed = await AppDialog.confirm(
        context,
        icon: OutlinedSvgAssets.exclamationTriangle,
        tone: AppDialogTone.ember,
        destructive: true,
        title: AppStrings.shortenProgramme,
        message: AppStrings.shortenProgrammeMessage,
        confirmLabel: DialogStrings.shortenProgram,
      );
      if (!confirmed || !mounted) return;
    }
    _controller.setDuration(weeks);
  }

  Future<void> _showWeekOptions(int index) async {
    final draft = ref.read(widget.provider).asData?.value.draft;
    final weeks = draft?.weeks ?? const [];
    if (index >= weeks.length) return;
    final week = weeks[index];
    final deload = week.weekType == WeekType.deload;
    final option = await WeekOptionsSheet.show(
      context,
      weekLabel: ProgrammeBuilderStrings.weekBlock(
        week.weekNumber,
        ProgrammeTrainingBlockDraft.forWeek(draft!.trainingBlocks, index)?.name,
      ),
      deload: deload,
      canRemove: weeks.length > 1,
    );
    if (option == null || !mounted) return;
    switch (option) {
      case WeekOption.duplicate:
        await _controller.duplicateWeek(index);
      case WeekOption.toggleDeload:
        _controller.setWeekType(
          weekIndex: index,
          type: deload ? WeekType.normal : WeekType.deload,
        );
      case WeekOption.remove:
        await _controller.removeWeek(index);
    }
  }

  Future<void> _showDaySheet(TrainingDay day) async {
    final draft = ref.read(widget.provider).asData?.value.draft;
    final weeks = draft?.weeks ?? const [];
    if (_weekIndex >= weeks.length) return;
    final week = weeks[_weekIndex];
    final slots = [
      for (final entry in (week.slots ?? const []).asMap().entries)
        if (entry.value.scheduledDayIndex == day.index) entry,
    ];
    final action = await ScheduleDaySheet.show(
      context,
      dayLabel: day.fullDisplayLabel,
      weekLabel: ProgrammeBuilderStrings.weekBlock(
        week.weekNumber,
        ProgrammeTrainingBlockDraft.forWeek(
          draft!.trainingBlocks,
          _weekIndex,
        )?.name,
      ),
      slots: slots,
      canRepeat: _canRepeatWeek(_weekIndex),
      repeatedSlots: _repeatedSlotIndices,
    );
    if (action == null || !mounted) return;
    switch (action.kind) {
      case ScheduleDayActionKind.assign:
        _assignDayTemplate(day, action.slotIndex);
      case ScheduleDayActionKind.trainingDay:
        _controller.setTrainingDay(day, true, weekIndex: _weekIndex);
      case ScheduleDayActionKind.restDay:
        _controller.setTrainingDay(day, false, weekIndex: _weekIndex);
      case ScheduleDayActionKind.repeat:
        await _repeatAssignedWorkout(
          _weekIndex,
          action.slotIndex!,
          confirm: true,
        );
      case ScheduleDayActionKind.clear:
        _controller.clearSlotTemplate(_weekIndex, action.slotIndex!);
    }
  }

  void _assignDayTemplate(TrainingDay day, int? slotIndex) {
    if (slotIndex == null) {
      _controller.setTrainingDay(day, true, weekIndex: _weekIndex);
      final current = ref.read(widget.provider).asData?.value;
      slotIndex = current?.draft.weeks?[_weekIndex].slots?.indexWhere(
        (slot) => slot.scheduledDayIndex == TrainingDay.values.indexOf(day),
      );
    }
    if (slotIndex == null || slotIndex < 0) return;
    _showTemplateSheet(_weekIndex, slotIndex);
  }

  Future<void> _saveDraft() async {
    await _saveProgramme(asDraft: true);
  }

  /// Publishing a new or draft programme first asks whether to make it
  /// active (design: DlgPublished); other saves go straight through.
  Future<void> _publish() async {
    final current = ref.read(widget.provider).asData?.value;
    if (current == null || current.isSaving) return;
    if (current.draft.status != ProgramStatus.draft) {
      await _saveProgramme();
      return;
    }
    if (!_controller.checkPublishable()) return;
    final activeName = await _otherActiveProgrammeName(current.programmeId);
    if (!mounted) return;
    final activate = await PublishProgrammeDialog.show(
      context,
      programmeName: current.draft.name.trim(),
      currentActiveName: activeName,
    );
    if (activate == null || !mounted) return;
    await _saveProgramme(activate: activate);
  }

  Future<String?> _otherActiveProgrammeName(String? programmeId) async {
    try {
      final library = await ref.read(
        AppProviders.programmeLibraryControllerProvider.future,
      );
      return library.items
          .where((item) => item.active && item.id != programmeId)
          .firstOrNull
          ?.name;
    } on Object {
      // Without the library the dialog simply omits the active programme.
      return null;
    }
  }

  Future<void> _saveProgramme({
    bool asDraft = false,
    bool activate = false,
  }) async {
    _lastSaveWasDraft = asDraft;
    String? savedId;
    if (asDraft) {
      await _controller.saveDraft();
    } else {
      savedId = await _controller.saveProgramme();
    }
    final library = ref.read(
      AppProviders.programmeLibraryControllerProvider.notifier,
    );
    if (activate && savedId != null) {
      await library.activateProgramme(savedId);
    }
    // Activation logs and swallows its own failures: report what happened.
    final activated =
        activate &&
        (ref
                .read(AppProviders.programmeLibraryControllerProvider)
                .asData
                ?.value
                .items
                .any((item) => item.id == savedId && item.active) ??
            false);
    final savedState = ref
        .read(
          AppProviders.programmeBuilderControllerProvider((
            mode: widget.mode,
            programmeId: widget.state.programmeId,
          )),
        )
        .asData
        ?.value;
    final saved =
        savedState != null &&
        !savedState.hasValidationErrors &&
        savedState.phase != ProgrammeBuilderPhase.failure;
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? asDraft
                    ? AppStrings.programmeDraftSaved
                    : activated
                    ? AppStrings.programmeActivated
                    : AppStrings.programmeSaved
              : AppStrings.programmeSaveFailed,
        ),
      ),
    );
    if (!saved) return;

    final programmeId = widget.state.programmeId;
    setState(() => _allowPop = true);
    // Activating already reloaded the library.
    if (!activated) library.reload();
    if (programmeId != null) {
      ref
          .read(
            AppProviders.programmeCalendarControllerProvider(
              programmeId,
            ).notifier,
          )
          .reload();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop();
    });
  }

  bool _canRepeatWeek(int weekIndex) =>
      (ProgrammeTrainingBlockDraft.forWeek(
            widget.state.draft.trainingBlocks,
            weekIndex,
          )?.weekCount ??
          0) >
      1;

  Future<void> _repeatAssignedWorkout(
    int weekIndex,
    int slotIndex, {
    bool confirm = false,
  }) async {
    final current = ref.read(widget.provider).asData?.value;
    if (current == null || current.isSaving) return;
    final weeks = current.draft.weeks ?? [];
    if (weekIndex < 0 || weekIndex >= weeks.length) return;
    final slots = weeks[weekIndex].slots ?? [];
    if (slotIndex < 0 ||
        slotIndex >= slots.length ||
        slots[slotIndex].template == null) {
      return;
    }
    final block = ProgrammeTrainingBlockDraft.forWeek(
      current.draft.trainingBlocks,
      weekIndex,
    );
    if (block == null || block.weekCount < 2) return;
    if (confirm) {
      final day =
          TrainingDay.values[slots[slotIndex].scheduledDayIndex %
              TrainingDay.values.length];
      final confirmed = await AppDialog.confirm(
        context,
        icon: OutlinedSvgAssets.arrowPath,
        title: AppStrings.programmeWorkoutScope,
        message: AppStrings.programmeRepeatWorkoutConfirm(
          day.fullDisplayLabel,
          block.name,
        ),
        confirmLabel: AppStrings.programmeRepeatInBlock,
        cancelLabel: AppStrings.programmeCustomDay,
      );
      if (!confirmed || !mounted) return;
    }
    _controller.repeatWorkoutAcrossBlock(
      weekIndex: weekIndex,
      slotIndex: slotIndex,
    );
  }

  void _showTemplateSheet(int weekIndex, int slotIndex) {
    final state = widget.state;
    final templates =
        state.draft.weeks
            ?.expand((w) => w.slots ?? [])
            .map((s) => s.template)
            .whereType<ProgrammeBuilderTemplateDraft>()
            .toList() ??
        <ProgrammeBuilderTemplateDraft>[];

    final listUseCase = ref.read(AppProviders.listSavedWorkoutsUseCaseProvider);
    listUseCase
        .execute()
        .then((savedWorkouts) {
          if (!mounted) return;
          _showTemplateSheetWithData(
            weekIndex: weekIndex,
            slotIndex: slotIndex,
            templates: templates,
            savedWorkouts: savedWorkouts,
          );
        })
        .catchError((_) {
          if (!mounted) return;
          _showTemplateSheetWithData(
            weekIndex: weekIndex,
            slotIndex: slotIndex,
            templates: templates,
          );
        });
  }

  void _showTemplateSheetWithData({
    required int weekIndex,
    required int slotIndex,
    required List<ProgrammeBuilderTemplateDraft> templates,
    List<SavedWorkoutListItem>? savedWorkouts,
  }) {
    var repeatAcrossBlock = false;
    showModalBottomSheet<bool?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: context.colorScheme.surface.withValues(alpha: 0),
      builder: (ctx) => TemplateReassignmentBottomSheet(
        availableTemplates: templates,
        savedWorkouts: savedWorkouts,
        assignmentScope: _canRepeatWeek(weekIndex)
            ? ProgrammeWorkoutScopeSelector(
                onChanged: (repeat) => repeatAcrossBlock = repeat,
              )
            : null,
        onSelected: (template) async {
          await _controller.assignTemplateToSlot(
            weekIndex: weekIndex,
            slotIndex: slotIndex,
            template: template,
          );
          if (repeatAcrossBlock && mounted) {
            await _repeatAssignedWorkout(weekIndex, slotIndex);
          }
          _selectAssignedWorkout(weekIndex, slotIndex);
        },
        onSelectSavedWorkout: (item) {
          _importSavedWorkoutAsTemplate(
            weekIndex: weekIndex,
            slotIndex: slotIndex,
            savedWorkoutId: item.id,
            repeatAcrossBlock: repeatAcrossBlock,
          );
        },
      ),
    ).then((shouldCreate) {
      if (shouldCreate == true) {
        _createProgrammeTemplate(
          weekIndex,
          slotIndex,
          repeatAcrossBlock: repeatAcrossBlock,
        );
      }
    });
  }

  void _importSavedWorkoutAsTemplate({
    required int weekIndex,
    required int slotIndex,
    required String savedWorkoutId,
    bool repeatAcrossBlock = false,
  }) {
    final repo = ref.read(AppProviders.savedWorkoutRepositoryProvider);
    repo
        .getSavedWorkout(savedWorkoutId)
        .then((aggregate) async {
          if (aggregate == null || !mounted) return;
          final converter = const SavedWorkoutToTemplateConverter();
          final template = converter.convert(aggregate);
          await _controller.assignTemplateToSlot(
            weekIndex: weekIndex,
            slotIndex: slotIndex,
            template: template,
          );
          if (repeatAcrossBlock && mounted) {
            await _repeatAssignedWorkout(weekIndex, slotIndex);
          }
          _selectAssignedWorkout(weekIndex, slotIndex);
        })
        .catchError((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(AppStrings.workoutLoadFailed)));
        });
  }

  Future<void> _createProgrammeTemplate(
    int weekIndex,
    int? slotIndex, {
    bool repeatAcrossBlock = false,
  }) async {
    if (!mounted) return;
    ref.invalidate(
      AppProviders.workoutBuilderControllerProvider((
        mode: WorkoutBuilderMode.programmeTemplate,
        savedWorkoutId: null,
      )),
    );
    final draft = await context.pushNamed<WorkoutBuilderDraft>(
      AppRoutes.programmeWorkoutBuilderCreate().name,
    );
    if (draft == null || !mounted) return;
    await _controller.assignWorkoutDraftToSlot(
      weekIndex: weekIndex,
      slotIndex: slotIndex,
      draft: draft,
    );
    if (!mounted) return;
    final assignedSlot =
        slotIndex ??
        ((ref
                    .read(widget.provider)
                    .asData
                    ?.value
                    .draft
                    .weeks?[weekIndex]
                    .slots
                    ?.length ??
                1) -
            1);
    if (repeatAcrossBlock && mounted) {
      await _repeatAssignedWorkout(weekIndex, assignedSlot);
    }
    if (!mounted) return;
    _selectAssignedWorkout(weekIndex, assignedSlot);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.templateCreated)));
  }

  void _showSupersetSheet(int weekIndex, int slotIndex) {
    final weeks = widget.state.draft.weeks ?? [];
    if (weekIndex >= weeks.length) return;
    final slots = weeks[weekIndex].slots ?? [];
    if (slotIndex >= slots.length) return;
    final template = slots[slotIndex].template;
    if (template == null || template.exercises.isEmpty) return;

    final exercises = template.exercises;
    final selected = <String>{
      ...template.exercises
          .where((e) => e.supersetGroupId != null)
          .map((e) => e.id),
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colorScheme.surface.withValues(alpha: 0),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return ProgrammeSupersetEditorSheet(
              exercises: exercises,
              selectedExerciseIds: selected,
              activeGroupId: exercises.any((e) => e.supersetGroupId != null)
                  ? exercises
                        .firstWhere(
                          (e) => e.supersetGroupId != null,
                          orElse: () => exercises.first,
                        )
                        .supersetGroupId
                  : null,
              onToggleSelection: (id) {
                setSheetState(() {
                  selected.contains(id)
                      ? selected.remove(id)
                      : selected.add(id);
                });
              },
              onCreateSuperset: () {
                if (selected.length >= 2) {
                  _controller.createTemplateSuperset(
                    templateId: template.id,
                    selectedExerciseIds: selected.toList(),
                  );
                  ctx.pop();
                }
              },
              onRemoveMember: (exerciseId) {
                _controller.removeTemplateExerciseFromSuperset(
                  templateId: template.id,
                  exerciseId: exerciseId,
                );
                ctx.pop();
              },
              onDeleteGroup: () {
                final groupId = exercises
                    .firstWhere(
                      (e) => e.supersetGroupId != null,
                      orElse: () => exercises.first,
                    )
                    .supersetGroupId;
                if (groupId != null) {
                  _controller.deleteTemplateSuperset(
                    templateId: template.id,
                    groupId: groupId,
                  );
                }
                ctx.pop();
              },
            );
          },
        );
      },
    );
  }
}

class _BuilderScaffold extends StatelessWidget {
  const _BuilderScaffold({required this.mode, required this.child});

  final ProgrammeBuilderMode mode;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppProgrammeV2Tokens.pagePadding,
                vertical: AppSpacing.sm,
              ),
              child: AppPageHeader(
                key: const ValueKey('programme_builder_header'),
                title: ProgrammeBuilderHeaderTitle.of(mode),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Header title for each builder mode.
abstract final class ProgrammeBuilderHeaderTitle {
  static String of(ProgrammeBuilderMode mode) => switch (mode) {
    ProgrammeBuilderMode.create => ProgrammeBuilderStrings.newProgram,
    ProgrammeBuilderMode.edit => ProgrammeBuilderStrings.editProgram,
    ProgrammeBuilderMode.duplicate => ProgrammeBuilderStrings.duplicateProgram,
  };
}

class _ErrorStateView extends ConsumerWidget {
  const _ErrorStateView({required this.provider});

  final AsyncNotifierProvider<ProgrammeBuilderController, ProgrammeBuilderState>
  provider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              OutlinedSvgAssets.exclamationCircle,
              width: AppSizing.iconXxl,
              height: AppSizing.iconXxl,
              colorFilter: ColorFilter.mode(
                context.colorScheme.error,
                BlendMode.srcIn,
              ),
            ),
            AppWhiteSpace.hMd,
            Text(
              AppStrings.programmeLoadFailed,
              style: AppTextStyles.bodyLg.copyWith(
                color: context.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            AppWhiteSpace.hMd,
            FilledButton(
              onPressed: () => ref.invalidate(provider),
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _ValidationBanner extends StatelessWidget {
  const _ValidationBanner({required this.errors});

  final List<ProgrammeBuilderValidationError> errors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.theme.brightness == Brightness.light
            ? AedifyLightColors.errorSurface
            : AedifyDarkColors.errorSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: context.colorScheme.error.withValues(alpha: 0.24),
          width: AppSizing.hairlineStrokeWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SvgPicture.asset(
                  OutlinedSvgAssets.exclamationTriangle,
                  width: AppSizing.iconMd,
                  height: AppSizing.iconMd,
                  colorFilter: ColorFilter.mode(
                    context.colorScheme.error,
                    BlendMode.srcIn,
                  ),
                ),
                AppWhiteSpace.wSm,
                Expanded(
                  child: Text(
                    AppStrings.programmeInvalid,
                    style: AppTextStyles.labelMd.copyWith(
                      color: context.colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            AppWhiteSpace.hSm,
            ...errors.map(
              (error) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  error.message,
                  style: AppTextStyles.bodySm.copyWith(
                    color: context.colorScheme.onErrorContainer,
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
