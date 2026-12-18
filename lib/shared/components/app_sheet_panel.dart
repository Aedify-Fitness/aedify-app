import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// v2 bottom-sheet shell: handle, title + subtitle, round close.
class AppSheetPanel extends StatelessWidget {
  const AppSheetPanel({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final List<Widget> children;

  static Future<T?> show<T>(BuildContext context, Widget sheet) =>
      showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: context.colorScheme.scrim,
        builder: (_) => sheet,
      );

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        border: Border(top: BorderSide(color: context.semanticColors.line)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: AppStatsTokens.sheetHorizontal,
          right: AppStatsTokens.sheetHorizontal,
          top: AppStatsTokens.sheetTop,
          bottom:
              AppStatsTokens.sheetBottom + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: AppSizing.handleWidth,
                height: AppSizing.handleHeight,
                decoration: BoxDecoration(
                  color: context.semanticColors.line,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
            const SizedBox(height: AppStatsTokens.sheetGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: AppTextStyles.headlineMd.copyWith(
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      if (subtitle != null) ...[
                        AppWhiteSpace.hXs,
                        Text(
                          subtitle!,
                          style: AppTextStyles.bodySm.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AppWhiteSpace.wMd,
                const AppSheetCloseButton(),
              ],
            ),
            for (final child in children) ...[
              const SizedBox(height: AppStatsTokens.sheetGap),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// Round 36 px close button used by v2 sheets.
class AppSheetCloseButton extends StatelessWidget {
  const AppSheetCloseButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('app_sheet_close'),
    tooltip: AppStrings.close,
    onPressed: () => context.pop(),
    style: IconButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      fixedSize: const Size.square(AppStatsTokens.closeSize),
      minimumSize: const Size.square(AppStatsTokens.closeSize),
    ),
    icon: SvgPicture.asset(
      OutlinedSvgAssets.xMark,
      width: AppStatsTokens.closeIconSize,
      height: AppStatsTokens.closeIconSize,
      colorFilter: ColorFilter.mode(
        context.colorScheme.onSurface,
        BlendMode.srcIn,
      ),
    ),
  );
}

/// Pill buttons used by v2 sheets and dialogs.
abstract final class AppPillButtons {
  static ButtonStyle primary(BuildContext context) => FilledButton.styleFrom(
    backgroundColor: context.colorScheme.primary,
    foregroundColor: context.colorScheme.onPrimary,
    minimumSize: const Size.fromHeight(AppStatsTokens.primaryButtonHeight),
    shape: const StadiumBorder(),
    textStyle: AppTextStyles.labelMd,
  );

  static ButtonStyle secondary(BuildContext context) => FilledButton.styleFrom(
    backgroundColor: context.semanticColors.surface2,
    foregroundColor: context.colorScheme.onSurface,
    minimumSize: const Size(
      AppSizing.minTouchTarget,
      AppStatsTokens.secondaryButtonHeight,
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.heroPadding),
    shape: const StadiumBorder(),
    textStyle: AppTextStyles.labelMd,
  );
}
