import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/application/generation_form_controller.dart';
import 'package:aedify/features/ai_generation/application/generation_providers.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/features/ai_generation/presentation/generation_labels.dart';
import 'package:aedify/features/ai_generation/presentation/widgets/generation_parts.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_format.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_equipment_step.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/components/app_switch_card.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Asks what to generate: one workout for today, or a program.
class GenerationFormScreen extends ConsumerStatefulWidget {
  const GenerationFormScreen({
    super.key,
    this.scope = GenerationScope.today,
    this.fromProgrammeId,
  });

  final GenerationScope scope;
  final String? fromProgrammeId;

  @override
  ConsumerState<GenerationFormScreen> createState() =>
      _GenerationFormScreenState();
}

class _GenerationFormScreenState extends ConsumerState<GenerationFormScreen> {
  final _intent = TextEditingController();
  final _note = TextEditingController();

  late final _provider = GenerationProviders.form((
    scope: widget.scope,
    fromProgrammeId: widget.fromProgrammeId,
  ));

  @override
  void dispose() {
    _intent.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!ref.read(_provider.notifier).check()) return;
    final form = ref.read(_provider).asData!.value!;
    if (form.needsPathChoice) {
      await context.pushNamed(
        AppRoutes.generateBeginnerPath().name,
        extra: form.request,
      );
      return;
    }
    if (await GenerationFlow.run(context, ref, form.request) && mounted) {
      context.pushReplacementNamed(AppRoutes.generateReview().name);
    }
  }

  Future<void> _addStrengthData() async {
    await context.pushNamed(AppRoutes.profile().name);
    if (mounted) await ref.read(_provider.notifier).refreshStrengthBasis();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final form = state.asData?.value;
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppAccountTokens.pagePadding,
                vertical: AppAccountTokens.pageTop,
              ),
              child: AppPageHeader(title: AiGenerationStrings.generateWithAi),
            ),
            Expanded(
              child: form != null
                  ? _Fields(
                      form: form,
                      intent: _intent,
                      note: _note,
                      onChanged: ref.read(_provider.notifier).change,
                      onAddStrengthData: _addStrengthData,
                    )
                  : state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _Unavailable(
                      message: state.hasError
                          ? AiGenerationStrings.loadFailed
                          : AiGenerationStrings.noProfile,
                      onRetry: () => ref.invalidate(_provider),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: form == null
          ? null
          : ProgrammeFooter(
              backLabel: AiGenerationStrings.back,
              onBack: () => AppPageHeader.goBack(context),
              nextKey: const ValueKey('generation_submit'),
              nextLabel: form.needsPathChoice
                  ? AppStrings.continueLabel
                  : AiGenerationStrings.generate,
              onNext: _generate,
            ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(
              color: context.colorScheme.onSurface,
            ),
          ),
          AppWhiteSpace.hMd,
          TextButton(
            onPressed: onRetry,
            child: const Text(AppStrings.tryAgain),
          ),
        ],
      ),
    ),
  );
}

typedef _Edit =
    void Function(GenerationRequest Function(GenerationRequest request) edit);

class _Fields extends StatelessWidget {
  const _Fields({
    required this.form,
    required this.intent,
    required this.note,
    required this.onChanged,
    required this.onAddStrengthData,
  });

  final GenerationForm form;
  final TextEditingController intent;
  final TextEditingController note;
  final _Edit onChanged;
  final VoidCallback onAddStrengthData;

  static Set<T> _toggled<T>(Set<T> values, T value) =>
      values.contains(value) ? values.difference({value}) : {...values, value};

  String? _problem(GenerationGap gap, String message) =>
      form.showGaps && form.gaps.contains(gap) ? message : null;

  @override
  Widget build(BuildContext context) {
    final request = form.request;
    return ListView(
      key: const ValueKey('generation_form'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(
        left: AppAccountTokens.pagePadding,
        right: AppAccountTokens.pagePadding,
        bottom: AppSpacing.xl,
      ),
      children: [
        Text(
          AiGenerationStrings.formIntro,
          style: AppTextStyles.bodySm.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        AppWhiteSpace.hMd,
        if (form.sourceName case final name?)
          GenerationNote(text: AiGenerationStrings.repeatingFrom(name))
        else
          AppSegmentedTabs(
            labels: const [
              AiGenerationStrings.today,
              AiGenerationStrings.programme,
            ],
            selectedIndex: request.scope.index,
            keyPrefix: 'generation_scope',
            onSelected: (index) => onChanged(
              (request) =>
                  request.copyWith(scope: GenerationScope.values[index]),
            ),
          ),
        if (!request.isProgramme && request.replacesTodaysWorkout != null) ...[
          AppWhiteSpace.hMd,
          GenerationNote(
            text: AiGenerationStrings.standsInFor(
              request.replacesTodaysWorkout!,
            ),
          ),
        ],
        GenerationSection(
          label: AiGenerationStrings.goals,
          suffix: AiGenerationStrings.pickAny,
          problem: _problem(GenerationGap.goals, AiGenerationStrings.needGoal),
          child: GenerationChips<GoalTag>(
            keyPrefix: 'generation_goal',
            choices: form.goalChoices,
            label: OnboardingFormat.goal,
            isSelected: request.goals.contains,
            isEnabled: (goal) =>
                form.hasStrengthBasis || goal != GoalTag.increaseStrength,
            onTap: (goal) => onChanged(
              (request) =>
                  request.copyWith(goals: _toggled(request.goals, goal)),
            ),
          ),
        ),
        if (!form.hasStrengthBasis) ...[
          AppWhiteSpace.hSm,
          GenerationNote(
            key: const ValueKey('generation_strength_locked'),
            text: AiGenerationStrings.strengthLocked,
            actionLabel: AiGenerationStrings.addStrengthData,
            onAction: onAddStrengthData,
          ),
        ],
        if (request.isProgramme)
          ..._programme(context, request)
        else
          ..._today(request),
        GenerationSection(
          label: AiGenerationStrings.sessionLength,
          child: GenerationChips<int>(
            keyPrefix: 'generation_length',
            exclusive: true,
            choices: GenerationRequest.sessionLengths,
            label: AiGenerationStrings.minutes,
            isSelected: (minutes) => minutes == request.sessionMinutes,
            onTap: (minutes) => onChanged(
              (request) => request.copyWith(sessionMinutes: minutes),
            ),
          ),
        ),
        GenerationSection(
          label: AiGenerationStrings.equipment,
          suffix: AiGenerationStrings.pickAny,
          problem: _problem(
            GenerationGap.equipment,
            AiGenerationStrings.needEquipment,
          ),
          child: GenerationChips<EquipmentTag>(
            keyPrefix: 'generation_equipment',
            choices: {
              EquipmentTag.bodyweight,
              ...OnboardingEquipment.gridTags,
              ...request.equipment,
            },
            label: GenerationLabels.equipment,
            isSelected: request.equipment.contains,
            onTap: (tag) => onChanged(
              (request) =>
                  request.copyWith(equipment: _toggled(request.equipment, tag)),
            ),
          ),
        ),
        if (!request.isProgramme) ...[
          AppWhiteSpace.hLg,
          AppSwitchCard(
            key: const ValueKey('generation_warmup'),
            label: AiGenerationStrings.warmup,
            value: request.includeWarmup,
            onChanged: (value) =>
                onChanged((request) => request.copyWith(includeWarmup: value)),
          ),
          AppSwitchCard(
            key: const ValueKey('generation_cooldown'),
            label: AiGenerationStrings.cooldown,
            value: request.includeCooldown,
            onChanged: (value) => onChanged(
              (request) => request.copyWith(includeCooldown: value),
            ),
          ),
        ],
        GenerationSection(
          label: AiGenerationStrings.note,
          suffix: AiGenerationStrings.optional,
          child: _TextBox(
            key: const ValueKey('generation_note'),
            controller: note,
            hint: AiGenerationStrings.noteHint,
            onChanged: (text) =>
                onChanged((request) => request.copyWith(note: text)),
          ),
        ),
        AppWhiteSpace.hXs,
        Text(
          AiGenerationStrings.noteSent,
          style: AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w400,
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  List<Widget> _today(GenerationRequest request) => [
    GenerationSection(
      label: AiGenerationStrings.focus,
      child: GenerationChips<WorkoutSplit>(
        keyPrefix: 'generation_split',
        exclusive: true,
        choices: WorkoutSplit.values,
        label: GenerationLabels.split,
        isSelected: (split) =>
            request.muscles.isEmpty && request.split == split,
        onTap: (split) => onChanged(
          (request) => request.copyWith(split: split, muscles: const {}),
        ),
      ),
    ),
    GenerationSection(
      label: AiGenerationStrings.specificMuscles,
      suffix: AiGenerationStrings.optional,
      child: GenerationChips<BodymapBucket>(
        keyPrefix: 'generation_muscle',
        choices: [
          for (final muscle in BodymapBucket.values)
            if (muscle != BodymapBucket.neck && muscle != BodymapBucket.feet)
              muscle,
        ],
        label: (muscle) => muscle.label,
        isSelected: request.muscles.contains,
        onTap: (muscle) => onChanged(
          (request) =>
              request.copyWith(muscles: _toggled(request.muscles, muscle)),
        ),
      ),
    ),
    GenerationSection(
      label: AiGenerationStrings.intent,
      suffix: AiGenerationStrings.optional,
      child: _TextBox(
        key: const ValueKey('generation_intent'),
        controller: intent,
        hint: AiGenerationStrings.intentHint,
        onChanged: (text) =>
            onChanged((request) => request.copyWith(intent: text)),
      ),
    ),
  ];

  List<Widget> _programme(BuildContext context, GenerationRequest request) => [
    GenerationSection(
      label: AiGenerationStrings.trainingDays,
      suffix: AiGenerationStrings.pickAny,
      problem: _problem(
        GenerationGap.trainingDays,
        AiGenerationStrings.needDays,
      ),
      child: GenerationChips<TrainingDay>(
        keyPrefix: 'generation_day',
        choices: TrainingDay.values,
        label: (day) => day.displayLabel,
        isSelected: request.trainingDays.contains,
        onTap: (day) => onChanged(
          (request) => request.copyWith(
            trainingDays: _toggled(request.trainingDays, day),
          ),
        ),
      ),
    ),
    AppWhiteSpace.hLg,
    GenerationStepper(
      id: 'generation_weeks',
      label: AiGenerationStrings.weeks,
      value: AiGenerationStrings.weekCount(request.weeks),
      lessLabel: AiGenerationStrings.fewerWeeks,
      moreLabel: AiGenerationStrings.moreWeeks,
      onLess: request.weeks <= GenerationRequest.minWeeks
          ? null
          : () => onChanged(
              (request) => request.copyWith(weeks: request.weeks - 1),
            ),
      onMore: request.weeks >= GenerationRequest.maxWeeks
          ? null
          : () => onChanged(
              (request) => request.copyWith(weeks: request.weeks + 1),
            ),
    ),
    // Beginner paths have their own fixed way of progressing.
    if (!form.isBeginner)
      GenerationSection(
        label: AiGenerationStrings.periodisation,
        suffix: AiGenerationStrings.optional,
        child: GenerationChips<PeriodisationModel?>(
          keyPrefix: 'generation_periodisation',
          exclusive: true,
          choices: const [null, ...PeriodisationModel.values],
          label: GenerationLabels.periodisation,
          isSelected: (model) => model == request.periodisation,
          onTap: (model) =>
              onChanged((request) => request.copyWith(periodisation: model)),
        ),
      ),
  ];
}

class _TextBox extends StatelessWidget {
  const _TextBox({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ProgrammeTextField(
    controller: controller,
    hint: hint,
    maxLines: 4,
    maxLength: GenerationRequest.maxNoteLength,
    onChanged: onChanged,
  );
}
