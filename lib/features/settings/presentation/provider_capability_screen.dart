import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/settings/application/settings_summary_providers.dart';
import 'package:aedify/features/settings/domain/byok_config_view_data.dart';
import 'package:aedify/features/settings/domain/provider_capability_view_data.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:aedify/shared/domain/provider_validation_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// One app feature and whether the selected model can run it.
class CapabilityFeature {
  const CapabilityFeature({
    required this.id,
    required this.label,
    required this.detail,
    required this.available,
  });

  final String id;
  final String label;
  final String detail;
  final bool available;

  /// Maps raw model capabilities to app features, with the same rules as
  /// the provider gate (text, JSON schema mode, image input).
  static List<CapabilityFeature> fromCapability(
    ProviderCapabilityViewData c, {
    required bool physiqueEnabled,
  }) {
    final structured = c.supportsTextInput && c.supportsJsonSchemaMode;
    final structuredDetail = !c.supportsTextInput
        ? AppStrings.capNeedsText
        : c.supportsJsonSchemaMode
        ? AppStrings.capStructuredOutput
        : AppStrings.capNeedsStructuredOutput;
    return [
      CapabilityFeature(
        id: 'workout-generation',
        label: AppStrings.capWorkoutGeneration,
        detail: structuredDetail,
        available: structured,
      ),
      CapabilityFeature(
        id: 'programme-generation',
        label: AppStrings.capProgrammeGeneration,
        detail: structuredDetail,
        available: structured,
      ),
      CapabilityFeature(
        id: 'trainer-chat',
        label: AppStrings.capTrainerChat,
        detail: !c.supportsTextInput
            ? AppStrings.capNeedsText
            : c.supportsStreaming
            ? AppStrings.capStreamingReplies
            : AppStrings.capTextReplies,
        available: c.supportsTextInput,
      ),
      CapabilityFeature(
        id: 'screenshot-import',
        label: AppStrings.capScreenshotImport,
        detail: c.supportsImageInput
            ? AppStrings.capImageInput
            : AppStrings.capNeedsImage,
        available: c.supportsImageInput,
      ),
      CapabilityFeature(
        id: 'physique-analysis',
        label: AppStrings.capPhysiqueAnalysis,
        detail: !c.supportsImageInput
            ? AppStrings.capNeedsImage
            : physiqueEnabled
            ? AppStrings.capImageInput
            : AppStrings.capOptionalOff,
        available: c.supportsImageInput && physiqueEnabled,
      ),
    ];
  }
}

/// "Model capabilities" (design: Capabilities).
class ProviderCapabilityScreen extends ConsumerWidget {
  const ProviderCapabilityScreen({
    super.key,
    required this.providerName,
    required this.modelName,
  });

  final String providerName;
  final String modelName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = AiProviderName.fromDb(providerName);
    final family = AppProviders.providerCapabilityControllerProvider((
      providerName: provider,
      modelName: modelName,
    ));
    final controller = ref.watch(family);
    final summary = ref
        .watch(
          SettingsSummaryProviders.modelSummaryProvider((
            provider: provider,
            model: modelName,
          )),
        )
        .asData
        ?.value;
    final physiqueEnabled = ref
        .watch(AppProviders.featureFlagsProvider)
        .physiqueAnalysisEnabled;
    void retry() => ref.read(family.notifier).reload();

    final modelLabel = summary?.option?.displayName ?? modelName;
    final header = _ModelCard(name: modelLabel, config: summary?.config);

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppAccountTokens.pagePadding,
            vertical: AppAccountTokens.pageTop,
          ),
          children: [
            const AppPageHeader(title: AppStrings.providerCapabilityTitle),
            AppWhiteSpace.hMd,
            header,
            AppWhiteSpace.hMd,
            ...controller.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (_, _) => [
                _Unavailable(
                  message: AppErrorStrings.providerCapabilityLoadFailedMessage,
                  onRetry: retry,
                ),
              ],
              data: (state) {
                final capability = state.capability;
                if (capability == null) {
                  return [
                    _Unavailable(
                      message:
                          state.errorMessage ??
                          AppErrorStrings.providerCapabilityUnknownMessage,
                      onRetry: retry,
                    ),
                  ];
                }
                final features = CapabilityFeature.fromCapability(
                  capability,
                  physiqueEnabled: physiqueEnabled,
                );
                return [
                  AppGroupCard(
                    children: [
                      for (final feature in features)
                        _FeatureRow(feature: feature),
                    ],
                  ),
                  if (summary?.option != null) ...[
                    AppWhiteSpace.hMd,
                    _CostCard(cost: summary!.option!.estimatedCostPerWorkout),
                  ],
                  AppWhiteSpace.hMd,
                  Text(
                    AppStrings.capabilitiesNote,
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w400,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  AppWhiteSpace.hSm,
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: context.semanticColors.blueText,
                      minimumSize: const Size.fromHeight(
                        AppAccountTokens.textButtonHeight,
                      ),
                      textStyle: AppTextStyles.labelMd,
                    ),
                    onPressed: retry,
                    child: const Text(AppStrings.refreshCapabilities),
                  ),
                ];
              },
            ),
            AppWhiteSpace.hMd,
          ],
        ),
      ),
    );
  }
}

/// "Selected model" card with the key status badge.
class _ModelCard extends StatelessWidget {
  const _ModelCard({required this.name, required this.config});

  final String name;
  final ByokConfigViewData? config;

  (String, AppRowValueTone)? get _badge {
    final c = config;
    if (c == null) return null;
    if (!c.hasKey) return (AppStrings.noKeySaved, AppRowValueTone.plain);
    return switch (c.lastValidationStatus) {
      ProviderValidationStatus.valid => (
        AppStrings.keyValid,
        AppRowValueTone.on,
      ),
      ProviderValidationStatus.invalid => (
        AppStrings.keyNotValid,
        AppRowValueTone.plain,
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final badge = _badge;
    return _Card(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.selectedModel,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w400,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                AppWhiteSpace.hXxs,
                Text(
                  name,
                  key: const ValueKey('provider-capability-model'),
                  style: AppTextStyles.titleMd.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (badge != null) ...[
            AppWhiteSpace.wMd,
            AppValueBadge(label: badge.$1, tone: badge.$2),
          ],
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppAccountTokens.cardPadding),
    decoration: BoxDecoration(
      color: context.colorScheme.surfaceContainerLowest,
      border: Border.all(color: context.semanticColors.line),
      borderRadius: BorderRadius.circular(AppAccountTokens.groupRadius),
    ),
    child: child,
  );
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.feature});

  final CapabilityFeature feature;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final yes = feature.available;
    final state = yes ? AppStrings.enabled : AppStrings.disabled;
    return Semantics(
      key: ValueKey('provider-capability-${feature.id}'),
      label: '${feature.label}, $state, ${feature.detail}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppAccountTokens.rowHorizontal,
          vertical: AppAccountTokens.rowVertical,
        ),
        child: Row(
          children: [
            Container(
              key: ValueKey(
                'provider-capability-${feature.id}-'
                '${yes ? 'available' : 'unavailable'}',
              ),
              width: AppAccountTokens.capIcon,
              height: AppAccountTokens.capIcon,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: yes ? scheme.primary : context.semanticColors.surface2,
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset(
                yes ? OutlinedSvgAssets.check : OutlinedSvgAssets.xMark,
                width: AppAccountTokens.capGlyph,
                height: AppAccountTokens.capGlyph,
                colorFilter: ColorFilter.mode(
                  yes ? scheme.onPrimary : scheme.onSurfaceVariant,
                  BlendMode.srcIn,
                ),
              ),
            ),
            AppWhiteSpace.wMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    feature.label,
                    style: AppTextStyles.labelMd.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                  AppWhiteSpace.hXxs,
                  Text(
                    feature.detail,
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w400,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CostCard extends StatelessWidget {
  const _CostCard({required this.cost});

  final String cost;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return _Card(
      child: Row(
        children: [
          Expanded(
            child: Text(
              AppStrings.estimatedCostLabel,
              style: AppTextStyles.bodyMd.copyWith(color: scheme.onSurface),
            ),
          ),
          AppWhiteSpace.wMd,
          Text(
            cost,
            key: const ValueKey('provider-capability-cost'),
            style: AppTextStyles.titleMd.copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.providerCapabilityUnavailable,
            style: AppTextStyles.labelMd.copyWith(
              color: context.colorScheme.onSurface,
            ),
          ),
          AppWhiteSpace.hXs,
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: AppTextStyles.bodySm.copyWith(color: semantic.ember),
            ),
          ),
          AppWhiteSpace.hMd,
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: semantic.surface2,
              foregroundColor: context.colorScheme.onSurface,
              minimumSize: const Size.fromHeight(
                AppAccountTokens.textButtonHeight,
              ),
              shape: const StadiumBorder(),
              textStyle: AppTextStyles.labelMd,
            ),
            onPressed: onRetry,
            child: const Text(AppStrings.retry),
          ),
        ],
      ),
    );
  }
}
