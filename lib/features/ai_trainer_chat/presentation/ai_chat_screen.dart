import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/app_bottom_navigation_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// AI tab: opens the generator and links to the key setup. The trainer chat
/// is not built yet, so the tab explains what is coming (design: AiChat).
class AiChatScreen extends ConsumerWidget {
  const AiChatScreen({super.key});

  /// Whether an active provider config with a stored key exists.
  static final hasActiveKeyProvider = FutureProvider.autoDispose<bool>((
    ref,
  ) async {
    final config = await ref
        .read(AppProviders.byokRepositoryProvider)
        .getActiveConfig();
    return config?.hasKey ?? false;
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final hasKey = ref.watch(hasActiveKeyProvider).asData?.value ?? false;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: AppBottomNavigationContentInset(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppAccountTokens.pagePadding,
              vertical: AppAccountTokens.pageTop,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    AppStrings.aiTabTitle,
                    style: AppTextStyles.pageTitle.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                AppWhiteSpace.hLg,
                AppGroupCard(
                  title: AiGenerationStrings.generateWithAi,
                  children: [
                    AppGroupRow(
                      key: const ValueKey('ai_tab_generate_workout'),
                      label: AiGenerationStrings.generateWorkout,
                      onTap: () => GenerationFlow.openForm(context),
                    ),
                    AppGroupRow(
                      key: const ValueKey('ai_tab_generate_programme'),
                      label: AiGenerationStrings.generateProgramme,
                      onTap: () => GenerationFlow.openForm(
                        context,
                        scope: GenerationScope.programme,
                      ),
                    ),
                  ],
                ),
                AppWhiteSpace.hLg,
                const _ComingSoonCard(),
                AppWhiteSpace.hLg,
                const _Prompts(),
                AppWhiteSpace.hLg,
                FilledButton(
                  key: const ValueKey<String>('ai_tab_key'),
                  style: AppPillButtons.primary(context).copyWith(
                    minimumSize: const WidgetStatePropertyAll(
                      Size.fromHeight(AppAccountTokens.primaryButtonHeight),
                    ),
                  ),
                  onPressed: () async {
                    await context.pushNamed(AppRoutes.byokSettings().name);
                    ref.invalidate(hasActiveKeyProvider);
                  },
                  child: Text(
                    hasKey ? AppStrings.aiManageKey : AppStrings.aiAddKey,
                  ),
                ),
                AppWhiteSpace.hSm,
                Text(
                  AppStrings.aiWorksWithout,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w400,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                AppWhiteSpace.hMd,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ComingSoonCard extends StatelessWidget {
  const _ComingSoonCard();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = context.semanticColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.heroPadding,
        vertical: AppAccountTokens.comingSoonPadding,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(AppAccountTokens.comingSoonRadius),
      ),
      child: Column(
        children: [
          Container(
            width: AppAccountTokens.heroTile,
            height: AppAccountTokens.heroTile,
            decoration: BoxDecoration(
              color: colors.irisSoft,
              borderRadius: BorderRadius.circular(
                AppAccountTokens.heroTileRadius,
              ),
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              OutlinedSvgAssets.sparkles,
              width: AppAccountTokens.heroGlyph,
              height: AppAccountTokens.heroGlyph,
              colorFilter: ColorFilter.mode(colors.iris, BlendMode.srcIn),
            ),
          ),
          AppWhiteSpace.hRoomy,
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppAccountTokens.badgeLargeHorizontal,
              vertical: AppAccountTokens.badgeLargeVertical,
            ),
            decoration: BoxDecoration(
              color: colors.surface2,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: Text(
              AppStrings.aiComingSoon,
              style: AppTextStyles.labelXs.copyWith(color: scheme.onSurface),
            ),
          ),
          AppWhiteSpace.hRoomy,
          Semantics(
            header: true,
            child: Text(
              AppStrings.aiComingSoonHeading,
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
            AppStrings.aiComingSoonBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Prompts extends StatelessWidget {
  const _Prompts();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Opacity(
      opacity: AppAccountTokens.promptOpacity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.aiComingSoonPromptsLabel,
            style: AppTextStyles.labelSm.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          for (final prompt in AppStrings.aiComingSoonPrompts) ...[
            AppWhiteSpace.hSm,
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.roomy,
                vertical: AppSpacing.compact,
              ),
              decoration: BoxDecoration(
                color: context.semanticColors.surface2,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppAccountTokens.promptRadius),
                  topRight: Radius.circular(AppAccountTokens.promptRadius),
                  bottomRight: Radius.circular(AppAccountTokens.promptRadius),
                  bottomLeft: Radius.circular(
                    AppAccountTokens.promptTailRadius,
                  ),
                ),
              ),
              child: Text(
                prompt,
                style: AppTextStyles.bodySm.copyWith(color: scheme.onSurface),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
