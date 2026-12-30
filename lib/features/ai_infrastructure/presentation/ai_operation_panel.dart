import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_input_service.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_state.dart';
import 'package:aedify/features/ai_infrastructure/domain/ai_consent_copy.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// One AI run in plain words: what is happening, and what the user can do.
class AiOperationPanel extends StatelessWidget {
  const AiOperationPanel({
    super.key,
    required this.state,
    required this.onConsent,
    required this.onConfirmCost,
    required this.onCancel,
    required this.onRetry,
    required this.onRepairAgain,
    required this.onOpenSettings,
    this.onReview,
  });

  final AiOperationState state;
  final VoidCallback onConsent;
  final VoidCallback onConfirmCost;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onRepairAgain;
  final VoidCallback onOpenSettings;

  /// Opens the draft. Hidden when the host shows the draft itself.
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final view = _view();
    if (view == null) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatusMark(icon: view.icon, isBusy: state.phase.isWorking),
              AppWhiteSpace.wMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      view.title,
                      style: AppTextStyles.titleMd.copyWith(
                        color: context.colorScheme.onSurface,
                      ),
                    ),
                    for (final line in view.lines) ...[
                      AppWhiteSpace.hXs,
                      Text(
                        line,
                        style: AppTextStyles.bodySm.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (view.primary case final action?) ...[
          AppWhiteSpace.hLg,
          FilledButton(
            key: ValueKey('ai-${action.id}'),
            style: AppPillButtons.primary(context),
            onPressed: action.onTap,
            child: Text(action.label, textAlign: TextAlign.center),
          ),
        ],
        if (view.secondary case final action?) ...[
          AppWhiteSpace.hSm,
          FilledButton(
            key: ValueKey('ai-${action.id}'),
            style: AppPillButtons.secondary(context),
            onPressed: action.onTap,
            child: Text(action.label, textAlign: TextAlign.center),
          ),
        ],
      ],
    );
  }

  _Action get _cancel => _Action('cancel', AppStrings.cancel, onCancel);
  _Action get _retry => _Action('retry', AppStrings.tryAgain, onRetry);
  _Action get _settings =>
      _Action('settings', AppStrings.aiOpenSettings, onOpenSettings);

  _PanelView? _view() => switch (state.phase) {
    AiOperationPhase.idle => null,
    AiOperationPhase.checkingProvider => _busy(AppStrings.aiPhaseChecking),
    AiOperationPhase.buildingPrompt => _busy(AppStrings.aiPhaseBuilding),
    AiOperationPhase.sending => _busy(AppStrings.aiPhaseSending),
    AiOperationPhase.streaming => _busy(AppStrings.aiPhaseStreaming),
    AiOperationPhase.validating => _busy(AppStrings.aiPhaseValidating),
    AiOperationPhase.repairing => _busy(AppStrings.aiPhaseRepairing),
    AiOperationPhase.awaitingConsent => _PanelView(
      icon: OutlinedSvgAssets.shieldCheck,
      title: AppStrings.aiConsentTitle,
      lines: [
        for (final type in state.missingConsents) AiConsentCopy.summary(type),
      ],
      primary: _Action('consent', AppStrings.aiConsentAccept, onConsent),
      secondary: _cancel,
    ),
    AiOperationPhase.awaitingCostConfirmation => _PanelView(
      icon: OutlinedSvgAssets.currencyDollar,
      title: AppStrings.aiCostTitle,
      lines: [
        switch (state.estimatedCostUsd) {
          null => AppStrings.aiCostUnknown,
          final cost => AppStrings.aiCostEstimate(
            '\$${cost.toStringAsFixed(2)}',
          ),
        },
      ],
      primary: _Action('cost', AppStrings.aiCostConfirm, onConfirmCost),
      secondary: _cancel,
    ),
    AiOperationPhase.blockedProviderNotConfigured => _PanelView(
      icon: OutlinedSvgAssets.key,
      title: AppStrings.aiSetupTitle,
      lines: _errorLines,
      primary: _settings,
    ),
    AiOperationPhase.blockedCapability => _PanelView(
      icon: OutlinedSvgAssets.cpuChip,
      title: AppStrings.aiCapabilityTitle,
      lines: _errorLines,
      primary: _settings,
    ),
    AiOperationPhase.needsInput => _PanelView(
      icon: OutlinedSvgAssets.pencilSquare,
      title: AppStrings.aiNeedsInputTitle,
      lines: _needsInputLines,
    ),
    AiOperationPhase.reviewReady => _PanelView(
      icon: OutlinedSvgAssets.checkCircle,
      title: AppStrings.aiReviewReadyTitle,
      lines: const [AppStrings.aiReviewReadyBody],
      primary: onReview == null
          ? null
          : _Action('review', AppStrings.continueLabel, onReview!),
    ),
    AiOperationPhase.saved => const _PanelView(
      icon: OutlinedSvgAssets.checkCircle,
      title: AppStrings.aiSavedTitle,
    ),
    AiOperationPhase.cancelled => _PanelView(
      icon: OutlinedSvgAssets.xCircle,
      title: AppStrings.aiCancelledTitle,
      lines: _errorLines,
      primary: _retry,
    ),
    AiOperationPhase.failedRetryable => _PanelView(
      icon: OutlinedSvgAssets.exclamationTriangle,
      title: state.outcome is AiInvalidOutcome
          ? AppStrings.aiInvalidTitle
          : AppStrings.aiFailedTitle,
      lines: _errorLines,
      primary: _retry,
      secondary: state.canRepairAgain
          ? _Action('repair', AppStrings.aiRepairAgain, onRepairAgain)
          : null,
    ),
    AiOperationPhase.failedNonRetryable => _PanelView(
      icon: OutlinedSvgAssets.exclamationTriangle,
      title: AppStrings.aiFailedTitle,
      lines: _errorLines,
      primary: state.error?.action == AiErrorAction.openAiSettings
          ? _settings
          : null,
    ),
  };

  _PanelView _busy(String title) => _PanelView(
    icon: OutlinedSvgAssets.sparkles,
    title: title,
    lines: const [AppStrings.aiPhaseKeepOpen],
    secondary: _cancel,
  );

  List<String> get _errorLines => switch (state.outcome) {
    AiBlockedOutcome(:final message) when message.isNotEmpty => [message],
    _ => [if (state.error case final error?) error.message],
  };

  /// The model's own question, or the gap the app found before any call.
  List<String> get _needsInputLines => switch (state.outcome) {
    AiNeedsInputOutcome(:final message?) => [message],
    AiNeedsInputOutcome(:final missingFields) => [
      for (final field in missingFields)
        switch (field) {
          AiOperationInputService.missingStrengthBasis =>
            AppStrings.aiMissingStrengthBasis,
          AiOperationInputService.missingCandidates =>
            AppStrings.aiMissingCandidates,
          _ => AppStrings.aiMissingProfile,
        },
    ],
    _ => const [],
  };
}

class _Action {
  const _Action(this.id, this.label, this.onTap);

  final String id;
  final String label;
  final VoidCallback onTap;
}

class _PanelView {
  const _PanelView({
    required this.icon,
    required this.title,
    this.lines = const [],
    this.primary,
    this.secondary,
  });

  final String icon;
  final String title;
  final List<String> lines;
  final _Action? primary;
  final _Action? secondary;
}

class _StatusMark extends StatelessWidget {
  const _StatusMark({required this.icon, required this.isBusy});

  final String icon;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: AppSizing.iconMd,
      child: isBusy
          ? const CircularProgressIndicator(strokeWidth: AppSpacing.xxs)
          : SvgPicture.asset(
              icon,
              colorFilter: ColorFilter.mode(
                context.colorScheme.secondary,
                BlendMode.srcIn,
              ),
            ),
    ),
  );
}
