import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/application/generated_draft_controller.dart';
import 'package:aedify/features/ai_generation/application/generation_providers.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/features/ai_generation/presentation/generation_labels.dart';
import 'package:aedify/features/ai_generation/presentation/widgets/generated_exercise_card.dart';
import 'package:aedify/features/ai_generation/presentation/widgets/generated_exercise_sheet.dart';
import 'package:aedify/features/ai_generation/presentation/widgets/generated_programme_tabs.dart';
import 'package:aedify/features/ai_generation/presentation/widgets/generation_parts.dart';
import 'package:aedify/features/ai_generation/presentation/widgets/regenerate_sheet.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/features/programmes/presentation/widgets/publish_programme_dialog.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/components/app_empty_state.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Shows a checked draft. Nothing is stored until the user saves it here.
class GeneratedReviewScreen extends ConsumerStatefulWidget {
  const GeneratedReviewScreen({super.key});

  @override
  ConsumerState<GeneratedReviewScreen> createState() =>
      _GeneratedReviewScreenState();
}

class _GeneratedReviewScreenState extends ConsumerState<GeneratedReviewScreen> {
  static const _minMainExercises = 4;
  static const _maxMainExercises = 8;

  final _name = TextEditingController();
  int _tab = 0;
  int _workout = 0;

  /// The draft last shown. It stays visible while a saved or discarded one
  /// leaves the screen.
  GeneratedDraft? _shown;

  /// Set once the draft is saved or discarded, so leaving asks nothing.
  bool _isDone = false;

  GeneratedDraftController get _drafts =>
      ref.read(GenerationProviders.draft.notifier);

  @override
  void initState() {
    super.initState();
    _name.text = ref.read(GenerationProviders.draft).draft?.name ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final discard =
        ref.read(GenerationProviders.draft).draft == null ||
        await AppDialog.confirm(
          context,
          icon: OutlinedSvgAssets.trash,
          title: AiGenerationStrings.discardTitle,
          message: AiGenerationStrings.discardBody,
          confirmLabel: AiGenerationStrings.discard,
          cancelLabel: AiGenerationStrings.keepReviewing,
          confirmKey: const ValueKey('review_discard_confirm'),
          tone: AppDialogTone.ember,
          destructive: true,
        );
    if (!discard || !mounted) return;
    setState(() => _isDone = true);
    AppPageHeader.goBack(context);
    _drafts.discard();
  }

  Future<void> _regenerate(GeneratedDraft draft) async {
    final wish = await RegenerateSheet.show(context);
    if (wish == null || !mounted) return;
    final request = draft.request.copyWith(
      feedback: GenerationFeedback(text: wish, previousOutline: draft.outline),
    );
    if (!await GenerationFlow.run(context, ref, request) || !mounted) return;
    setState(() {
      _tab = 0;
      _workout = 0;
      _name.text = ref.read(GenerationProviders.draft).draft?.name ?? '';
    });
  }

  Future<void> _saveWorkout({required bool start}) async {
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = await _drafts.save();
    if (id == null || !mounted) return;
    setState(() => _isDone = true);
    if (start) {
      router.pushReplacementNamed(
        AppRoutes.workoutRunnerSavedWorkout().name,
        pathParameters: {'id': id},
      );
      return;
    }
    messenger.showSnackBar(
      const SnackBar(content: Text(AiGenerationStrings.workoutSaved)),
    );
    AppPageHeader.goBack(context);
  }

  Future<void> _saveProgramme(GeneratedDraft draft) async {
    if (draft.name.trim().isEmpty) return;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final active = ref
        .read(AppProviders.programmeLibraryControllerProvider)
        .asData
        ?.value
        .items
        .where((item) => item.active)
        .firstOrNull;
    final activate = await PublishProgrammeDialog.show(
      context,
      programmeName: draft.name.trim(),
      currentActiveName: active?.name,
    );
    if (activate == null || !mounted) return;
    final id = await _drafts.save(activate: activate);
    if (id == null || !mounted) return;
    setState(() => _isDone = true);
    messenger.showSnackBar(
      const SnackBar(content: Text(AiGenerationStrings.programmeSaved)),
    );
    router.pushReplacementNamed(
      AppRoutes.programmeCalendar().name,
      pathParameters: {'id': id},
    );
  }

  void _edit(
    GeneratedDraft draft,
    GeneratedWorkout workout,
    GeneratedExercise exercise,
  ) => AppSheetPanel.show<void>(
    context,
    GeneratedExerciseSheet(
      workoutKey: workout.key,
      exercise: exercise,
      units: draft.units,
      usedExerciseIds: {for (final item in workout.exercises) item.exerciseId},
      equipment: draft.request.equipment,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(GenerationProviders.draft);
    final draft = _shown = state.draft ?? _shown;
    final busy = state.isSaving || (draft != null && state.draft == null);
    return PopScope(
      canPop: _isDone || draft == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) _leave();
      },
      child: Scaffold(
        backgroundColor: context.colorScheme.surface,
        body: SafeArea(
          bottom: false,
          child: ListView(
            key: const ValueKey('generated_review'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppAccountTokens.pagePadding,
              vertical: AppAccountTokens.pageTop,
            ),
            children: [
              AppPageHeader(
                title: AiGenerationStrings.review,
                onBack: busy ? () {} : _leave,
              ),
              AppWhiteSpace.hMd,
              if (draft == null)
                const AppEmptyState(
                  iconAsset: OutlinedSvgAssets.sparkles,
                  title: AiGenerationStrings.nothingToReview,
                  message: AiGenerationStrings.nothingToReviewHint,
                )
              else
                ..._content(draft, state.error),
            ],
          ),
        ),
        bottomNavigationBar: switch (draft) {
          null => null,
          GeneratedWorkoutDraft() => ProgrammeFooter(
            backLabel: AiGenerationStrings.saveWorkout,
            onBack: busy ? null : () => _saveWorkout(start: false),
            nextLabel: AiGenerationStrings.startNow,
            nextKey: const ValueKey('review_start'),
            onNext: busy ? null : () => _saveWorkout(start: true),
            busy: busy,
          ),
          GeneratedProgrammeDraft() => ProgrammeFooter(
            backLabel: AiGenerationStrings.discardShort,
            onBack: busy ? null : _leave,
            nextLabel: AiGenerationStrings.saveProgramme,
            nextKey: const ValueKey('review_save'),
            onNext: busy ? null : () => _saveProgramme(draft),
            busy: busy,
          ),
        },
      ),
    );
  }

  List<Widget> _content(GeneratedDraft draft, GeneratedDraftError? error) {
    final muted = AppTextStyles.bodyMd.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    return [
      if (error != null) ...[
        GenerationNote(
          key: const ValueKey('review_error'),
          icon: OutlinedSvgAssets.exclamationTriangle,
          text: switch (error) {
            GeneratedDraftError.invalid => AiGenerationStrings.invalidDraft,
            GeneratedDraftError.saveFailed => AiGenerationStrings.saveFailed,
          },
        ),
        AppWhiteSpace.hMd,
      ],
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          const AppValueBadge(
            label: AppStrings.aiGenerated,
            tone: AppRowValueTone.on,
          ),
          if (draft.trainingStyle case final style?)
            AppValueBadge(
              label: GenerationLabels.style(style),
              tone: AppRowValueTone.on,
            ),
        ],
      ),
      AppWhiteSpace.hMd,
      const ProgrammeFieldLabel(AiGenerationStrings.name),
      AppWhiteSpace.hSm,
      ProgrammeTextField(
        key: const ValueKey('review_name'),
        controller: _name,
        maxLength: GenerationRequest.maxNameLength,
        errorText: draft.name.trim().isEmpty
            ? AiGenerationStrings.nameRequired
            : null,
        onChanged: _drafts.rename,
      ),
      if (draft.summary.isNotEmpty) ...[
        AppWhiteSpace.hMd,
        Text(draft.summary, style: muted),
      ],
      AppWhiteSpace.hMd,
      _Provenance(draft.provenance),
      for (final note in _notes(draft)) ...[
        AppWhiteSpace.hSm,
        GenerationNote(text: note),
      ],
      AppWhiteSpace.hLg,
      if (draft is GeneratedProgrammeDraft) ...[
        AppSegmentedTabs(
          labels: const [
            AiGenerationStrings.workouts,
            AiGenerationStrings.schedule,
            AiGenerationStrings.plan,
          ],
          selectedIndex: _tab,
          keyPrefix: 'review_tab',
          onSelected: (index) => setState(() => _tab = index),
        ),
        AppWhiteSpace.hMd,
      ],
      ...switch (draft) {
        GeneratedProgrammeDraft() when _tab == 1 => [
          GeneratedScheduleTab(draft: draft),
        ],
        GeneratedProgrammeDraft() when _tab == 2 => [
          GeneratedPlanTab(draft: draft),
        ],
        _ => _workouts(draft),
      },
      if (draft is GeneratedWorkoutDraft)
        for (final note in draft.notes) ...[
          AppWhiteSpace.hSm,
          Text(note, style: muted),
        ],
      AppWhiteSpace.hMd,
      TextButton(
        key: const ValueKey('review_regenerate'),
        onPressed: () => _regenerate(draft),
        style: TextButton.styleFrom(
          foregroundColor: context.semanticColors.blueText,
          minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
          textStyle: AppTextStyles.labelMd,
        ),
        child: const Text(AiGenerationStrings.regenerate),
      ),
    ];
  }

  List<Widget> _workouts(GeneratedDraft draft) {
    final workouts = draft.workouts;
    final workout = workouts[_workout.clamp(0, workouts.length - 1)];
    return [
      if (workouts.length > 1) ...[
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final (index, item) in workouts.indexed)
              ProgrammeChoiceChip(
                key: ValueKey('review_workout_$index'),
                label: item.name,
                selected: item.key == workout.key,
                onTap: () => setState(() => _workout = index),
              ),
          ],
        ),
        AppWhiteSpace.hSm,
      ],
      Text(
        [
          AiGenerationStrings.exerciseCount(workout.exercises.length),
          if (workout.durationMinutes case final minutes?)
            AiGenerationStrings.minutes(minutes),
        ].join(' · '),
        style: AppTextStyles.labelSm.copyWith(
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
      for (final exercise in workout.exercises) ...[
        AppWhiteSpace.hSm,
        GeneratedExerciseCard(
          key: ValueKey('review_exercise_${exercise.id}'),
          exercise: exercise,
          units: draft.units,
          showsRole: draft.showsRoles,
          onTap: () => _edit(draft, workout, exercise),
        ),
      ],
    ];
  }

  List<String> _notes(GeneratedDraft draft) {
    final main = draft is GeneratedWorkoutDraft
        ? draft.workout.exercises
              .where((exercise) => exercise.block.isTraining)
              .length
        : null;
    return [
      if (draft.trainingStyle != null) AiGenerationStrings.inspiredBy,
      if (draft.hasCalibration) AiGenerationStrings.calibration,
      if (main != null &&
          (main < _minMainExercises || main > _maxMainExercises))
        AiGenerationStrings.fewMainExercises(main),
    ];
  }
}

class _Provenance extends StatelessWidget {
  const _Provenance(this.provenance);

  final GenerationProvenance provenance;

  @override
  Widget build(BuildContext context) => AppGroupCard(
    children: [
      AppGroupRow(
        label: AiGenerationStrings.madeWith,
        value: [
          provenance.providerLabel,
          provenance.modelLabel,
        ].where((part) => part.isNotEmpty).join(' · '),
      ),
      AppGroupRow(
        label: AiGenerationStrings.checkStatus,
        value: provenance.wasRepaired
            ? AiGenerationStrings.checkedAfterRepair
            : provenance.warningCodes.isEmpty
            ? AiGenerationStrings.checked
            : AiGenerationStrings.checkedWithNotes(
                provenance.warningCodes.length,
              ),
        subtitle: GenerationLabels.warnings(provenance.warningCodes),
      ),
    ],
  );
}
