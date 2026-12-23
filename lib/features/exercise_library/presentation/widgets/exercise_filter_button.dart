import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 48 px square button beside a search field that opens the Filters sheet;
/// a badge shows how many sheet filters are on.
class ExerciseFilterButton extends StatelessWidget {
  const ExerciseFilterButton({
    super.key,
    required this.count,
    required this.onPressed,
  });

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final active = count > 0;
    return Semantics(
      button: true,
      label: ExerciseFilterStrings.filtersButton(count),
      excludeSemantics: true,
      child: Tooltip(
        message: ExerciseFilterStrings.filtersButton(count),
        excludeFromSemantics: true,
        child: Material(
          color: cs.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppLibraryTokens.searchRadius),
            side: BorderSide(
              color: active ? cs.primary : context.semanticColors.line,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: AppLibraryTokens.filterButtonSize,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  SvgPicture.asset(
                    OutlinedSvgAssets.adjustmentsHorizontal,
                    width: AppSizing.iconMd,
                    height: AppSizing.iconMd,
                    colorFilter: ColorFilter.mode(
                      active ? cs.primary : cs.onSurface,
                      BlendMode.srcIn,
                    ),
                  ),
                  if (active)
                    Positioned(
                      top: AppSpacing.xs,
                      right: AppSpacing.xs,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: AppLibraryTokens.filterBadgeSize,
                          minHeight: AppLibraryTokens.filterBadgeSize,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: cs.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$count',
                          textScaler: TextScaler.noScaling,
                          style: AppTextStyles.labelXs.copyWith(
                            color: cs.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
