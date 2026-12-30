import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding/onboarding_byok_form.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding/onboarding_byok_setup_surface.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Step 8 · AI setup: why AI is optional, plus the in-flow key form when
/// the user asks for it. The key goes only to secure storage via the BYOK
/// repository; it is never part of the onboarding draft.
class OnboardingAiStep extends StatelessWidget {
  const OnboardingAiStep({
    super.key,
    required this.draft,
    required this.onUpdateDraft,
    required this.showKeyForm,
  });

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;
  final bool showKeyForm;

  static const _benefits = [
    (
      OnboardingStrings.aiOptionalTitle,
      OnboardingStrings.aiOptionalBody,
      OutlinedSvgAssets.aiOptional,
    ),
    (
      OnboardingStrings.aiKeyTitle,
      OnboardingStrings.aiKeyBody,
      OutlinedSvgAssets.aiKey,
    ),
    (
      OnboardingStrings.aiPrivateTitle,
      OnboardingStrings.aiPrivateBody,
      OutlinedSvgAssets.aiPrivate,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (title, body, icon) in _benefits) ...[
          if (title != _benefits.first.$1)
            const SizedBox(height: AppOnboardingTokens.listGap),
          OnboardingCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OnboardingIconWell(
                  icon: icon,
                  size: AppOnboardingTokens.benefitIcon,
                  radius: AppOnboardingTokens.benefitIconRadius,
                  glyph: AppOnboardingTokens.benefitGlyph,
                  background: colors.irisSoft,
                  foreground: colors.iris,
                ),
                AppWhiteSpace.wRoomy,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.md,
                          color: scheme.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXs,
                      Text(
                        body,
                        style: AppTextStyles.bodySm.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if (showKeyForm || !draft.byokSkipped) ...[
          const SizedBox(height: AppOnboardingTokens.sectionGap),
          _KeyForm(draft: draft, onUpdateDraft: onUpdateDraft),
        ],
      ],
    );
  }
}

class _KeyForm extends ConsumerWidget {
  const _KeyForm({required this.draft, required this.onUpdateDraft});

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final optionsAsync = ref.watch(OnboardingProviders.byokOptionsProvider);
    final failure = OnboardingByokSetupSurface(
      child: Text(
        AppErrorStrings.byokLoadFailedMessage,
        style: AppTextStyles.bodyMd.copyWith(
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
    );
    return KeyedSubtree(
      key: const ValueKey<String>('onboarding_ai_key_form'),
      child: optionsAsync.when(
        loading: () => const OnboardingByokSetupSurface(
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => failure,
        data: (options) => options.isEmpty
            ? failure
            : OnboardingByokForm(
                options: options,
                draft: draft,
                onUpdateDraft: onUpdateDraft,
              ),
      ),
    );
  }
}
