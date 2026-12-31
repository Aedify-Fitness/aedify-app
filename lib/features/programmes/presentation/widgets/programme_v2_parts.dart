import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Whether the user's text size is large enough that side-by-side controls
/// should stack.
abstract final class ProgrammeTextScale {
  static bool isLarge(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(AppFontSizes.md) >
      AppFontSizes.md * AppProgrammeV2Tokens.footerStackScale;
}

/// Five labelled segments; done and current steps are filled.
class ProgrammeStepBar extends StatelessWidget {
  const ProgrammeStepBar({
    super.key,
    required this.step,
    required this.onSelect,
  });

  final int step;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    const labels = ProgrammeBuilderStrings.steps;
    return Semantics(
      label: ProgrammeBuilderStrings.stepOf(step),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: AppProgrammeV2Tokens.stepGap),
            Expanded(
              child: Semantics(
                button: true,
                selected: i == step,
                label: labels[i],
                excludeSemantics: true,
                child: InkWell(
                  key: ValueKey('programme_step_$i'),
                  onTap: () => onSelect(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          height: AppProgrammeV2Tokens.stepBar,
                          decoration: BoxDecoration(
                            color: i <= step
                                ? semantic.blueText
                                : semantic.surface2,
                            borderRadius: BorderRadius.circular(
                              AppProgrammeV2Tokens.stepBarRadius,
                            ),
                          ),
                        ),
                        const SizedBox(
                          height: AppProgrammeV2Tokens.stepLabelGap,
                        ),
                        Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSm.copyWith(
                            fontSize: AppFontSizes.xs,
                            fontWeight: FontWeight.w600,
                            color: i == step
                                ? cs.onSurface
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Step heading (22/600) and grey explainer.
class ProgrammeStepIntro extends StatelessWidget {
  const ProgrammeStepIntro({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTextStyles.headlineMd.copyWith(color: cs.onSurface),
          ),
        ),
        const SizedBox(height: AppProgrammeV2Tokens.introGap),
        Text(
          subtitle,
          style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Bold field label with an optional grey suffix.
class ProgrammeFieldLabel extends StatelessWidget {
  const ProgrammeFieldLabel(this.label, {super.key, this.suffix, this.small});

  final String label;
  final String? suffix;

  /// Uses the 13 px grey label of the block card.
  final bool? small;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    if (small == true) {
      return Text(
        suffix == null ? label : '$label $suffix',
        style: AppTextStyles.labelSm.copyWith(
          fontWeight: FontWeight.w400,
          color: cs.onSurfaceVariant,
        ),
      );
    }
    return Text.rich(
      TextSpan(
        text: label,
        children: [
          if (suffix != null)
            TextSpan(
              text: ' $suffix',
              style: AppTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w500,
                color: cs.onSurfaceVariant,
              ),
            ),
        ],
      ),
      style: AppTextStyles.bodySm.copyWith(
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    );
  }
}

/// Outlined text field used across the builder.
class ProgrammeTextField extends StatelessWidget {
  const ProgrammeTextField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hint,
    this.errorText,
    this.maxLines = 1,
    this.small = false,
    this.bold = true,
    this.capitalization = TextCapitalization.sentences,
    this.maxLength,
    this.keyboardType,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? hint;
  final String? errorText;
  final int maxLines;
  final bool small;
  final bool bold;
  final TextCapitalization capitalization;

  /// Longer input is cut off. No counter is shown.
  final int? maxLength;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final radius = small
        ? AppProgrammeV2Tokens.smallFieldRadius
        : AppProgrammeV2Tokens.fieldRadius;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: semantic.line),
    );
    final base = small ? AppTextStyles.bodyMd : AppTextStyles.bodyLg;
    final style = (maxLines > 1 ? AppTextStyles.bodyMd : base).copyWith(
      fontWeight: bold && maxLines == 1 ? FontWeight.w600 : FontWeight.w400,
      color: cs.onSurface,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: small
            ? AppProgrammeV2Tokens.smallFieldHeight
            : AppProgrammeV2Tokens.fieldHeight,
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLines: maxLines,
        minLines: maxLines > 1 ? 2 : 1,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        inputFormatters: [
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ],
        style: style,
        decoration: InputDecoration(
          filled: true,
          fillColor: small ? cs.surface : cs.surfaceContainerLowest,
          hintText: hint,
          errorText: errorText,
          hintStyle: style.copyWith(
            fontWeight: FontWeight.w400,
            color: cs.onSurfaceVariant,
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: small ? AppSpacing.controlGap : AppSpacing.roomy,
            vertical: small ? AppSpacing.compact : AppSpacing.roomy,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(
              color: semantic.blueText,
              width: AppProgrammeV2Tokens.openBorder,
            ),
          ),
          errorBorder: border.copyWith(borderSide: BorderSide(color: cs.error)),
          focusedErrorBorder: border.copyWith(
            borderSide: BorderSide(
              color: cs.error,
              width: AppProgrammeV2Tokens.openBorder,
            ),
          ),
        ),
      ),
    );
  }
}

/// Round outlined − / + button.
class ProgrammeRoundButton extends StatelessWidget {
  const ProgrammeRoundButton({
    super.key,
    required this.plus,
    required this.tooltip,
    required this.onPressed,
    this.size = AppProgrammeV2Tokens.stepperButton,
    this.outlined = true,
  });

  final bool plus;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: outlined ? cs.surface : Colors.transparent,
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: outlined
            ? CircleBorder(side: BorderSide(color: context.semanticColors.line))
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  AppProgrammeV2Tokens.dayCellRadius,
                ),
              ),
      ),
      icon: SvgPicture.asset(
        plus ? OutlinedSvgAssets.plus : OutlinedSvgAssets.minus,
        width: AppSizing.iconSm,
        height: AppSizing.iconSm,
        colorFilter: ColorFilter.mode(
          onPressed == null ? cs.onSurfaceVariant : cs.onSurface,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}

/// Single- or multi-choice pill (34 px).
class ProgrammeChoiceChip extends StatelessWidget {
  const ProgrammeChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.exclusive = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool exclusive;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: exclusive,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: selected ? cs.onPrimary : cs.onSurface,
            backgroundColor: selected ? cs.primary : Colors.transparent,
            minimumSize: const Size(
              AppProgrammeV2Tokens.chipHeight,
              AppProgrammeV2Tokens.chipHeight,
            ),
            tapTargetSize: MaterialTapTargetSize.padded,
            padding: const EdgeInsets.symmetric(
              horizontal: AppProgrammeV2Tokens.chipHorizontal,
            ),
            textStyle: AppTextStyles.labelSm.copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              inherit: false,
            ),
            shape: StadiumBorder(
              side: selected
                  ? BorderSide.none
                  : BorderSide(color: context.semanticColors.line),
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

/// White rounded card with a hairline border.
class ProgrammeCard extends StatelessWidget {
  const ProgrammeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppProgrammeV2Tokens.cardPadding),
    this.radius = AppProgrammeV2Tokens.cardRadius,
    this.highlighted = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: highlighted
          ? BorderSide(
              color: semantic.blueText,
              width: AppProgrammeV2Tokens.openBorder,
            )
          : BorderSide(color: semantic.line),
    );
    return Material(
      color: context.colorScheme.surfaceContainerLowest,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Dashed full-width button, e.g. "+ Add training block".
class ProgrammeDashedButton extends StatelessWidget {
  const ProgrammeDashedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = AppProgrammeV2Tokens.addHeight,
    this.radius = AppProgrammeV2Tokens.dashedRadius,
    this.fill = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double radius;

  /// Stretches to the full width; false sizes it to the label (chip).
  final bool fill;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: DashedBorderPainter(
      color: context.semanticColors.line,
      strokeWidth: AppSizing.strokeWidth,
      dashWidth: AppProgrammeV2Tokens.dash,
      gapWidth: AppProgrammeV2Tokens.dash,
      borderRadius: radius,
    ),
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: context.colorScheme.onSurface,
        minimumSize: fill ? Size.fromHeight(height) : Size(height, height),
        padding: fill
            ? null
            : const EdgeInsets.symmetric(
                horizontal: AppProgrammeV2Tokens.chipHorizontal,
              ),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        textStyle: AppTextStyles.bodySm.copyWith(
          fontWeight: FontWeight.w600,
          inherit: false,
        ),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );
}

/// Sticky footer: secondary (Back / Cancel) and the primary step action.
class ProgrammeFooter extends StatelessWidget {
  const ProgrammeFooter({
    super.key,
    required this.backLabel,
    required this.onBack,
    required this.nextLabel,
    required this.onNext,
    required this.nextKey,
    this.busy = false,
  });

  final String backLabel;
  final VoidCallback? onBack;
  final String nextLabel;
  final VoidCallback? onNext;
  final Key nextKey;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    // Large text stacks the buttons so the primary label never wraps into a
    // narrow column.
    final stacked = ProgrammeTextScale.isLarge(context);
    final back = FilledButton(
      key: const ValueKey('programme_builder_footer_back'),
      onPressed: onBack,
      style: FilledButton.styleFrom(
        backgroundColor: context.semanticColors.surface2,
        foregroundColor: cs.onSurface,
        minimumSize: const Size(
          AppSizing.minTouchTarget,
          AppProgrammeV2Tokens.footerHeight,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppProgrammeV2Tokens.footerBackHorizontal,
        ),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.bodyMd.copyWith(
          fontWeight: FontWeight.w600,
          inherit: false,
        ),
      ),
      child: Text(backLabel),
    );
    final next = FilledButton(
      key: nextKey,
      onPressed: onNext,
      style: FilledButton.styleFrom(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        minimumSize: const Size.fromHeight(AppProgrammeV2Tokens.footerHeight),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.bodyLg.copyWith(
          fontWeight: FontWeight.w600,
          inherit: false,
        ),
      ),
      child: busy
          ? SizedBox.square(
              dimension: AppSizing.iconSm,
              child: CircularProgressIndicator(
                strokeWidth: AppSizing.strokeWidth,
                color: cs.onPrimary,
              ),
            )
          : Text(
              nextLabel,
              textAlign: TextAlign.center,
              maxLines: AppProgrammeV2Tokens.footerLabelLines,
              overflow: TextOverflow.ellipsis,
            ),
    );
    return DecoratedBox(
      key: const ValueKey('programme_builder_next_bar'),
      decoration: BoxDecoration(color: cs.surface),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppProgrammeV2Tokens.pagePadding,
            right: AppProgrammeV2Tokens.pagePadding,
            top: AppSpacing.sm,
            bottom: AppSpacing.md,
          ),
          child: stacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    next,
                    const SizedBox(height: AppProgrammeV2Tokens.footerGap),
                    back,
                  ],
                )
              : Row(
                  children: [
                    back,
                    const SizedBox(width: AppProgrammeV2Tokens.footerGap),
                    Expanded(child: next),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Small header pill ("Save draft").
class ProgrammeHeaderPill extends StatelessWidget {
  const ProgrammeHeaderPill({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      foregroundColor: context.colorScheme.onSurface,
      minimumSize: const Size(
        AppSizing.minTouchTarget,
        AppSizing.minTouchTarget,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.roomy),
      shape: const StadiumBorder(),
      textStyle: AppTextStyles.bodySm.copyWith(
        fontWeight: FontWeight.w600,
        inherit: false,
      ),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppProgrammeV2Tokens.headerPillMax,
      ),
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    ),
  );
}
