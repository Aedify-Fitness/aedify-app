import 'package:aedify/shared/components/app_word_fit_text.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Round 44 px icon button on `surface2`, used in v2 page headers.
class AppRoundButton extends StatelessWidget {
  const AppRoundButton({
    super.key,
    required this.asset,
    required this.tooltip,
    required this.onPressed,
  });

  final String asset;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      fixedSize: const Size.square(AppAccountTokens.headerButton),
      minimumSize: const Size.square(AppAccountTokens.headerButton),
    ),
    icon: SvgPicture.asset(
      asset,
      width: AppAccountTokens.headerIcon,
      height: AppAccountTokens.headerIcon,
      colorFilter: ColorFilter.mode(
        context.colorScheme.onSurface,
        BlendMode.srcIn,
      ),
    ),
  );
}

/// v2 page header: round back button, 22 px title, optional trailing
/// button. Back pops, or goes Home when there is nothing to pop.
///
/// Long words shrink to fit instead of breaking (see [AppWordFitText]).
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.trailing,
    this.showBack = true,
    this.onBack,
    this.titleMaxLines,
  });

  final String title;

  /// Caps the title for pages whose title is user data (e.g. a workout
  /// name); the full title stays available to screen readers.
  final int? titleMaxLines;
  final Widget? trailing;
  final bool showBack;

  /// Overrides the default back behaviour ([goBack]).
  final VoidCallback? onBack;

  static void goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.home().name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showBack) ...[
          AppRoundButton(
            key: const ValueKey<String>('app_page_back'),
            asset: OutlinedSvgAssets.chevronBack,
            tooltip: AppStrings.backLabel,
            onPressed: onBack ?? () => goBack(context),
          ),
          AppWhiteSpace.wMd,
        ],
        Expanded(
          child: Semantics(
            header: true,
            label: titleMaxLines == null ? null : title,
            child: ExcludeSemantics(
              excluding: titleMaxLines != null,
              child: AppWordFitText(
                title,
                maxLines: titleMaxLines,
                overflow: titleMaxLines == null ? null : TextOverflow.ellipsis,
                style: AppTextStyles.headlineMd.copyWith(
                  color: context.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
        if (trailing != null) ...[AppWhiteSpace.wMd, trailing!],
      ],
    );
  }
}

/// Tone of an [AppGroupRow] value: plain text, or an iris "on" badge.
enum AppRowValueTone { plain, on }

/// White card with an uppercase title and hairline-separated rows.
class AppGroupCard extends StatelessWidget {
  const AppGroupCard({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final line = context.semanticColors.line;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerLowest,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(AppAccountTokens.groupRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(
                left: AppAccountTokens.rowHorizontal,
                right: AppAccountTokens.rowHorizontal,
                top: AppAccountTokens.groupTitleTop,
                bottom: AppAccountTokens.groupTitleBottom,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  title!.toUpperCase(),
                  style: AppTextStyles.overline.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          for (var i = 0; i < children.length; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                border: title != null || i > 0
                    ? Border(top: BorderSide(color: line))
                    : null,
              ),
              child: children[i],
            ),
        ],
      ),
    );
  }
}

/// Small status badge: plain grey text, or iris on iris-soft.
class AppValueBadge extends StatelessWidget {
  const AppValueBadge({
    super.key,
    required this.label,
    this.tone = AppRowValueTone.plain,
  });

  final String label;
  final AppRowValueTone tone;

  @override
  Widget build(BuildContext context) {
    final on = tone == AppRowValueTone.on;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppAccountTokens.badgeHorizontal,
        vertical: AppAccountTokens.badgeVertical,
      ),
      decoration: BoxDecoration(
        color: on ? context.semanticColors.irisSoft : null,
        borderRadius: BorderRadius.circular(AppAccountTokens.badgeRadius),
      ),
      child: Text(
        label,
        textAlign: TextAlign.end,
        style: AppTextStyles.labelSm.copyWith(
          color: on
              ? context.semanticColors.iris
              : context.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Tappable row: label (and optional subtitle), value and chevron.
///
/// At large text the value moves under the label so neither is squeezed.
class AppGroupRow extends StatelessWidget {
  const AppGroupRow({
    super.key,
    required this.label,
    this.subtitle,
    this.value,
    this.tone = AppRowValueTone.plain,
    this.badge = false,
    this.onTap,
    this.chevron = true,
    this.toggled,
  });

  final String label;
  final String? subtitle;
  final String? value;
  final AppRowValueTone tone;

  /// Shows [value] as an [AppValueBadge] instead of plain text.
  final bool badge;
  final VoidCallback? onTap;
  final bool chevron;

  /// When set, the row is announced as a switch in this state.
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final largeText =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
        AppFontSizes.sm * AppAccountTokens.largeTextScale;
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodyMd.copyWith(color: scheme.onSurface),
        ),
        if (subtitle != null) ...[
          AppWhiteSpace.hXxs,
          Text(
            subtitle!,
            style: AppTextStyles.labelXs.copyWith(
              fontWeight: FontWeight.w400,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
    final valueWidget = value == null
        ? null
        : badge || tone == AppRowValueTone.on
        ? AppValueBadge(label: value!, tone: tone)
        : Text(
            value!,
            textAlign: largeText ? TextAlign.start : TextAlign.end,
            style: AppTextStyles.bodySm.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          );
    final chevronIcon = chevron && onTap != null
        ? SvgPicture.asset(
            OutlinedSvgAssets.chevronRight,
            width: AppAccountTokens.rowChevron,
            height: AppAccountTokens.rowChevron,
            colorFilter: ColorFilter.mode(
              scheme.onSurfaceVariant,
              BlendMode.srcIn,
            ),
          )
        : null;

    final content = largeText
        ? Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    labels,
                    if (valueWidget != null) ...[
                      AppWhiteSpace.hXs,
                      valueWidget,
                    ],
                  ],
                ),
              ),
              if (chevronIcon != null) ...[AppWhiteSpace.wMd, chevronIcon],
            ],
          )
        : LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(child: labels),
                if (valueWidget != null) ...[
                  AppWhiteSpace.wMd,
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth:
                          constraints.maxWidth *
                          AppAccountTokens.rowValueMaxFraction,
                    ),
                    child: valueWidget,
                  ),
                ],
                if (chevronIcon != null) ...[AppWhiteSpace.wMd, chevronIcon],
              ],
            ),
          );

    return Semantics(
      button: onTap != null && toggled == null,
      toggled: toggled,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppAccountTokens.rowHorizontal,
              vertical: AppAccountTokens.rowVertical,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Grey chip used on "not on yet" pages.
class AppQuietChip extends StatelessWidget {
  const AppQuietChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppAccountTokens.chipHorizontal,
      vertical: AppAccountTokens.chipVertical,
    ),
    decoration: BoxDecoration(
      color: context.semanticColors.surface2,
      borderRadius: BorderRadius.circular(AppAccountTokens.chipRadius),
    ),
    child: Text(
      label,
      style: AppTextStyles.labelSm.copyWith(
        fontWeight: FontWeight.w500,
        color: context.colorScheme.onSurface,
      ),
    ),
  );
}
