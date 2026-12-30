import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/svg_assets_solid.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Brand lock-up: the Aedify mark followed by the word mark.
class OnboardingBrand extends StatelessWidget {
  const OnboardingBrand({
    super.key,
    required this.markWidth,
    required this.markHeight,
    required this.fontSize,
    this.vertical = false,
    this.gap = AppSpacing.compact,
  });

  final double markWidth;
  final double markHeight;
  final double fontSize;
  final bool vertical;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final children = [
      SvgPicture.asset(
        SolidSvgAssets.aedifyMark,
        width: markWidth,
        height: markHeight,
        theme: SvgTheme(currentColor: scheme.onSurface),
        excludeFromSemantics: true,
      ),
      SizedBox(width: gap, height: gap),
      Text(
        AppStrings.appTitle,
        style: AppTextStyles.headlineMd.copyWith(
          fontFamily: AppTextStyles.interTight,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: AppOnboardingTokens.brandTracking,
          color: scheme.onSurface,
        ),
      ),
    ];
    return vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: children)
        : Row(mainAxisSize: MainAxisSize.min, children: children);
  }
}

/// The unnumbered welcome page shown before step 1.
class OnboardingWelcome extends StatelessWidget {
  const OnboardingWelcome({super.key, required this.onStart});

  final VoidCallback onStart;

  static const _bullets = [
    OnboardingStrings.localFirstOnDevice,
    OnboardingStrings.localFirstAiOptional,
    OnboardingStrings.localFirstEditable,
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = context.semanticColors;
    final heroStyle = AppTextStyles.headlineXl.copyWith(
      fontFamily: AppTextStyles.interTight,
      fontSize: AppOnboardingTokens.welcomeHeroSize,
      height: AppOnboardingTokens.welcomeHeroHeight,
      fontWeight: FontWeight.w700,
      letterSpacing: AppOnboardingTokens.welcomeHeroTracking,
      color: scheme.onSurface,
    );
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey<String>('onboarding_welcome_scroll'),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppOnboardingTokens.welcomePadding,
                  vertical: AppOnboardingTokens.pagePadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: OnboardingBrand(
                        markWidth: AppOnboardingTokens.welcomeLogo,
                        markHeight: AppOnboardingTokens.welcomeLogoHeight,
                        fontSize: AppOnboardingTokens.brandWelcomeSize,
                      ),
                    ),
                    const SizedBox(height: AppOnboardingTokens.welcomeGap),
                    Semantics(
                      header: true,
                      child: Text.rich(
                        TextSpan(
                          text: '${OnboardingStrings.welcomeLineOne}\n',
                          children: [
                            TextSpan(
                              text: OnboardingStrings.welcomeLineTwo,
                              style: heroStyle.copyWith(color: colors.blueText),
                            ),
                          ],
                        ),
                        style: heroStyle,
                      ),
                    ),
                    AppWhiteSpace.hRoomy,
                    Text(
                      OnboardingStrings.welcomeBody,
                      style: AppTextStyles.titleMd.copyWith(
                        fontWeight: FontWeight.w400,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppOnboardingTokens.welcomeGap),
                    OnboardingCard(
                      key: const ValueKey<String>('onboarding_local_first'),
                      radius: AppOnboardingTokens.panelRadius,
                      padding: AppOnboardingTokens.panelPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            OnboardingStrings.localFirstTitle,
                            style: AppTextStyles.labelMd.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                          for (final bullet in _bullets) ...[
                            AppWhiteSpace.hControlGap,
                            _Bullet(text: bullet),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppOnboardingTokens.welcomeGap),
                    Container(
                      key: const ValueKey<String>('onboarding_intelligence'),
                      padding: const EdgeInsets.all(
                        AppOnboardingTokens.panelPadding,
                      ),
                      decoration: BoxDecoration(
                        color: colors.irisSoft,
                        borderRadius: BorderRadius.circular(
                          AppOnboardingTokens.panelRadius,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            OnboardingStrings.intelligenceTitle,
                            style: AppTextStyles.labelMd.copyWith(
                              color: colors.iris,
                            ),
                          ),
                          AppWhiteSpace.hSnug,
                          Text(
                            OnboardingStrings.intelligenceBody,
                            style: AppTextStyles.bodySm.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: AppOnboardingTokens.welcomePadding,
                right: AppOnboardingTokens.welcomePadding,
                bottom: AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OnboardingPrimaryButton(
                    key: const ValueKey<String>('onboarding_get_started'),
                    label: OnboardingStrings.getStarted,
                    onPressed: onStart,
                  ),
                  AppWhiteSpace.hSm,
                  Text(
                    OnboardingStrings.welcomeFooter,
                    textAlign: TextAlign.center,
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

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: AppOnboardingTokens.welcomeCheck,
          height: AppOnboardingTokens.welcomeCheck,
          decoration: BoxDecoration(
            color: scheme.primary,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: SvgPicture.asset(
              OutlinedSvgAssets.checkBold,
              width: AppOnboardingTokens.welcomeCheckGlyph,
              height: AppOnboardingTokens.welcomeCheckGlyph,
              colorFilter: ColorFilter.mode(scheme.onPrimary, BlendMode.srcIn),
            ),
          ),
        ),
        AppWhiteSpace.wCompact,
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodyMd.copyWith(color: scheme.onSurface),
          ),
        ),
      ],
    );
  }
}
