import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_welcome.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_ai_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_details_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_equipment_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_experience_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_goals_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_limitations_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_max_lifts_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_review_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_schedule_step.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Renders the current onboarding step and wires it to the controller.
class OnboardingStepView extends ConsumerStatefulWidget {
  const OnboardingStepView({super.key, required this.state});

  final OnboardingState state;

  @override
  ConsumerState<OnboardingStepView> createState() => _OnboardingStepViewState();
}

class _OnboardingStepViewState extends ConsumerState<OnboardingStepView> {
  bool _showKeyForm = false;

  @override
  void didUpdateWidget(OnboardingStepView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.currentStep != widget.state.currentStep) {
      _showKeyForm = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(
      AppProviders.onboardingControllerProvider.notifier,
    );
    final state = widget.state;
    final draft = state.draft;
    final step = state.currentStep;
    void update(OnboardingDraft next) => controller.updateDraft(next);
    void next() => controller.nextStep();

    if (step == OnboardingStep.welcome) {
      return OnboardingWelcome(onStart: next);
    }

    final continueButton = OnboardingPrimaryButton(
      key: const ValueKey<String>('onboarding_continue'),
      label: AppStrings.continueLabel,
      onPressed: next,
    );

    final (Widget content, List<Widget> footer) = switch (step) {
      OnboardingStep.welcome => (const SizedBox.shrink(), const <Widget>[]),
      OnboardingStep.details => (
        OnboardingDetailsStep(draft: draft, onUpdateDraft: update),
        [continueButton, _skip(next)],
      ),
      OnboardingStep.goals => (
        OnboardingGoalsStep(draft: draft, onUpdateDraft: update),
        [continueButton, _skip(next)],
      ),
      OnboardingStep.experience => (
        OnboardingExperienceStep(draft: draft, onUpdateDraft: update),
        [continueButton],
      ),
      OnboardingStep.schedule => (
        OnboardingScheduleStep(draft: draft, onUpdateDraft: update),
        [continueButton],
      ),
      OnboardingStep.equipment => (
        OnboardingEquipmentStep(draft: draft, onUpdateDraft: update),
        [
          OnboardingEquipmentFooter(
            equipment: draft.equipmentAccess,
            button: OnboardingPrimaryButton(
              key: const ValueKey<String>('onboarding_continue'),
              label: AppStrings.continueLabel,
              onPressed: () {
                // Bodyweight is always available; make sure it is saved
                // even when no tile was tapped.
                if (!draft.equipmentAccess.contains(EquipmentTag.bodyweight)) {
                  update(
                    draft.copyWith(
                      equipmentAccess: {
                        ...draft.equipmentAccess,
                        EquipmentTag.bodyweight,
                      },
                    ),
                  );
                }
                next();
              },
            ),
          ),
        ],
      ),
      OnboardingStep.limitations => (
        OnboardingLimitationsStep(draft: draft, onUpdateDraft: update),
        [continueButton],
      ),
      OnboardingStep.maxLifts => (
        OnboardingMaxLiftsStep(draft: draft, onUpdateDraft: update),
        [
          continueButton,
          OnboardingTextAction(
            key: const ValueKey<String>('onboarding_skip_lifts'),
            label: OnboardingStrings.dontKnowLifts,
            onPressed: () {
              update(OnboardingMaxLiftsStep.cleared(draft));
              next();
            },
          ),
        ],
      ),
      OnboardingStep.ai => (
        OnboardingAiStep(
          draft: draft,
          onUpdateDraft: update,
          showKeyForm: _showKeyForm,
        ),
        [
          OnboardingPrimaryButton(
            key: const ValueKey<String>('onboarding_continue'),
            label: draft.byokSkipped
                ? OnboardingStrings.skipAi
                : AppStrings.continueLabel,
            onPressed: next,
          ),
          if (draft.byokSkipped)
            OnboardingSecondaryButton(
              key: const ValueKey<String>('onboarding_add_key'),
              label: _showKeyForm
                  ? OnboardingStrings.hideKeyForm
                  : OnboardingStrings.addApiKey,
              onPressed: () => setState(() => _showKeyForm = !_showKeyForm),
            ),
        ],
      ),
      OnboardingStep.review => (
        OnboardingReviewStep(draft: draft, onJumpToStep: controller.jumpToStep),
        [
          OnboardingPrimaryButton(
            key: const ValueKey<String>('onboarding_finish'),
            label: AppStrings.finishSetup,
            loading: state.isSaving,
            onPressed: controller.completeOnboarding,
          ),
        ],
      ),
    };

    return _OnboardingStepScaffold(
      step: step,
      title: _title(step),
      subtitle: _subtitle(step),
      titleSuffix: switch (step) {
        OnboardingStep.maxLifts ||
        OnboardingStep.ai => OnboardingStrings.optional,
        _ => null,
      },
      message: state.validationMessage ?? state.errorMessage,
      onBack: controller.previousStep,
      stickyFooter: step == OnboardingStep.equipment,
      footer: footer,
      child: content,
    );
  }

  Widget _skip(VoidCallback next) => OnboardingTextAction(
    key: const ValueKey<String>('onboarding_skip'),
    label: AppStrings.skipForNow,
    onPressed: next,
  );

  static String _title(OnboardingStep step) => switch (step) {
    OnboardingStep.welcome => '',
    OnboardingStep.details => OnboardingStrings.detailsTitle,
    OnboardingStep.goals => OnboardingStrings.goalsTitle,
    OnboardingStep.experience => OnboardingStrings.experienceTitle,
    OnboardingStep.schedule => OnboardingStrings.scheduleTitle,
    OnboardingStep.equipment => OnboardingStrings.equipmentTitle,
    OnboardingStep.limitations => OnboardingStrings.limitsTitle,
    OnboardingStep.maxLifts => OnboardingStrings.maxLiftsTitle,
    OnboardingStep.ai => OnboardingStrings.aiTitle,
    OnboardingStep.review => OnboardingStrings.reviewTitle,
  };

  static String _subtitle(OnboardingStep step) => switch (step) {
    OnboardingStep.welcome => '',
    OnboardingStep.details => OnboardingStrings.detailsSubtitle,
    OnboardingStep.goals => OnboardingStrings.goalsSubtitle,
    OnboardingStep.experience => OnboardingStrings.experienceSubtitle,
    OnboardingStep.schedule => OnboardingStrings.scheduleSubtitle,
    OnboardingStep.equipment => OnboardingStrings.equipmentSubtitle,
    OnboardingStep.limitations => OnboardingStrings.limitsSubtitle,
    OnboardingStep.maxLifts => OnboardingStrings.maxLiftsSubtitle,
    OnboardingStep.ai => OnboardingStrings.aiSubtitle,
    OnboardingStep.review => OnboardingStrings.reviewSubtitle,
  };
}

/// Page frame for steps 1–9: progress bar, scrolling heading and content,
/// and a pinned footer.
class _OnboardingStepScaffold extends StatelessWidget {
  const _OnboardingStepScaffold({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.titleSuffix,
    required this.message,
    required this.onBack,
    required this.stickyFooter,
    required this.footer,
    required this.child,
  });

  final OnboardingStep step;
  final String title;
  final String subtitle;
  final String? titleSuffix;
  final String? message;
  final VoidCallback onBack;
  final bool stickyFooter;
  final List<Widget> footer;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: AppOnboardingTokens.pagePadding,
                right: AppOnboardingTokens.pagePadding,
                top: AppOnboardingTokens.topGap,
              ),
              child: OnboardingTopBar(step: step, onBack: onBack),
            ),
            Expanded(
              child: SingleChildScrollView(
                // A fresh scroll view per step starts each step at the top.
                key: ValueKey<String>('onboarding_scroll_${step.name}'),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppOnboardingTokens.pagePadding,
                  vertical: AppOnboardingTokens.sectionGap,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OnboardingHeading(
                      title: title,
                      subtitle: subtitle,
                      suffix: titleSuffix,
                    ),
                    const SizedBox(height: AppOnboardingTokens.sectionGap),
                    if (message != null) ...[
                      _Message(text: message!),
                      AppWhiteSpace.hMd,
                    ],
                    child,
                  ],
                ),
              ),
            ),
            Container(
              decoration: stickyFooter
                  ? BoxDecoration(
                      color: scheme.surface,
                      border: Border(
                        top: BorderSide(color: context.semanticColors.line),
                      ),
                    )
                  : null,
              padding: EdgeInsets.only(
                left: AppOnboardingTokens.pagePadding,
                right: AppOnboardingTokens.pagePadding,
                top: stickyFooter ? AppSpacing.roomy : AppSpacing.zero,
                bottom: AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in footer) ...[
                    if (item != footer.first)
                      const SizedBox(height: AppOnboardingTokens.footerGap),
                    item,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey<String>('onboarding_message'),
        padding: const EdgeInsets.all(AppSpacing.roomy),
        decoration: BoxDecoration(
          color: colors.emberSoft,
          borderRadius: BorderRadius.circular(AppOnboardingTokens.noteRadius),
        ),
        child: Text(
          text,
          style: AppTextStyles.labelSm.copyWith(color: colors.ember),
        ),
      ),
    );
  }
}
