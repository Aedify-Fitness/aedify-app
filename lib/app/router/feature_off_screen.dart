import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Which switched-off feature a [FeatureOffScreen] explains.
enum FeatureOff {
  ai(
    title: AppStrings.featureOffAiTitle,
    heading: AppStrings.featureOffAiHeading,
    body: AppStrings.featureOffAiBody,
    chips: AppStrings.featureOffAiChips,
    icon: OutlinedSvgAssets.sparkles,
  ),
  import(
    title: AppStrings.import,
    heading: AppStrings.featureOffImportHeading,
    body: AppStrings.featureOffImportBody,
    chips: AppStrings.featureOffImportChips,
    icon: OutlinedSvgAssets.arrowDownTray,
  ),
  sharing(
    title: AppStrings.sharing,
    heading: AppStrings.featureOffSharingHeading,
    body: AppStrings.featureOffSharingBody,
    chips: AppStrings.featureOffSharingChips,
    icon: OutlinedSvgAssets.share,
  ),
  progress(
    title: AppStrings.featureOffProgressTitle,
    heading: AppStrings.featureOffProgressHeading,
    body: AppStrings.featureOffProgressBody,
    chips: AppStrings.featureOffProgressChips,
    icon: OutlinedSvgAssets.camera,
  );

  const FeatureOff({
    required this.title,
    required this.heading,
    required this.body,
    required this.chips,
    required this.icon,
  });

  final String title;
  final String heading;
  final String body;
  final List<String> chips;
  final String icon;
}

/// "Feature not on yet" page shown when a feature flag is off
/// (design: FeatureOff).
class FeatureOffScreen extends StatelessWidget {
  const FeatureOffScreen({super.key, required this.feature});

  final FeatureOff feature;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppAccountTokens.pagePadding,
              vertical: AppAccountTokens.pageTop,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - AppAccountTokens.pageTop * 2,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppPageHeader(title: feature.title),
                    const Spacer(),
                    AppWhiteSpace.hLg,
                    _Explainer(feature: feature),
                    AppWhiteSpace.hLg,
                    const Spacer(),
                    FilledButton(
                      key: const ValueKey<String>('feature_off_home'),
                      style: AppPillButtons.secondary(context).copyWith(
                        minimumSize: const WidgetStatePropertyAll(
                          Size.fromHeight(
                            AppAccountTokens.secondaryButtonHeight,
                          ),
                        ),
                      ),
                      onPressed: () => context.goNamed(AppRoutes.home().name),
                      child: const Text(AppStrings.backToHome),
                    ),
                    AppWhiteSpace.hLg,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Explainer extends StatelessWidget {
  const _Explainer({required this.feature});

  final FeatureOff feature;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.controlGap),
      child: Column(
        children: [
          Container(
            width: AppAccountTokens.heroTile,
            height: AppAccountTokens.heroTile,
            decoration: BoxDecoration(
              color: context.semanticColors.surface2,
              borderRadius: BorderRadius.circular(
                AppAccountTokens.heroTileRadius,
              ),
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              feature.icon,
              width: AppAccountTokens.heroGlyph,
              height: AppAccountTokens.heroGlyph,
              colorFilter: ColorFilter.mode(
                scheme.onSurfaceVariant,
                BlendMode.srcIn,
              ),
            ),
          ),
          AppWhiteSpace.hRoomy,
          Semantics(
            header: true,
            child: Text(
              feature.heading,
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineXs.copyWith(
                fontFamily: AppTextStyles.interTight,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          AppWhiteSpace.hRoomy,
          Text(
            feature.body,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          AppWhiteSpace.hMd,
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final chip in feature.chips) AppQuietChip(label: chip),
            ],
          ),
        ],
      ),
    );
  }
}
