import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Layout helpers shared by the onboarding steps.
class OnboardingLayout {
  OnboardingLayout._();

  /// True when the user's text scale is large enough that side-by-side
  /// layouts should stack.
  static bool largeText(BuildContext context) {
    final scaled = MediaQuery.textScalerOf(context).scale(AppFontSizes.sm);
    return scaled > AppFontSizes.sm * AppOnboardingTokens.largeTextScale;
  }

  /// Text style for the brand numerals and titles (Inter Tight).
  static TextStyle title(BuildContext context) =>
      AppTextStyles.headlineLg.copyWith(
        fontFamily: AppTextStyles.interTight,
        color: context.colorScheme.onSurface,
      );
}

/// Round back button, nine-segment progress bar and "n / 9" counter.
class OnboardingTopBar extends StatelessWidget {
  const OnboardingTopBar({super.key, required this.step, required this.onBack});

  final OnboardingStep step;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    const total = OnboardingStep.numberedCount;
    final current = step.number;
    final colors = context.semanticColors;
    return Row(
      children: [
        OnboardingRoundButton(
          key: const ValueKey<String>('onboarding_back'),
          icon: OutlinedSvgAssets.chevronBack,
          tooltip: AppStrings.backLabel,
          onPressed: onBack,
        ),
        AppWhiteSpace.wControlGap,
        Expanded(
          child: Semantics(
            label: OnboardingStrings.stepSemantics(current, total),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0)
                      const SizedBox(width: AppOnboardingTokens.segmentGap),
                    Expanded(
                      child: Container(
                        key: ValueKey<String>('onboarding_progress_segment_$i'),
                        height: AppOnboardingTokens.segmentHeight,
                        decoration: BoxDecoration(
                          color: i < current
                              ? colors.blueText
                              : colors.surface2,
                          borderRadius: BorderRadius.circular(
                            AppOnboardingTokens.segmentRadius,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        AppWhiteSpace.wControlGap,
        ExcludeSemantics(
          child: Text(
            OnboardingStrings.stepCount(current, total),
            key: const ValueKey<String>('onboarding_step_count'),
            style: AppTextStyles.labelSm.copyWith(
              fontFamily: AppTextStyles.interTight,
              fontWeight: FontWeight.w400,
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// 44 px circular icon button on `surface2`.
class OnboardingRoundButton extends StatelessWidget {
  const OnboardingRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final String icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: context.semanticColors.surface2,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: AppOnboardingTokens.backButton,
            child: Center(
              child: SvgPicture.asset(
                icon,
                width: AppOnboardingTokens.backIcon,
                height: AppOnboardingTokens.backIcon,
                colorFilter: ColorFilter.mode(
                  context.colorScheme.onSurface,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Step title (with an optional muted suffix such as "(optional)") and
/// subtitle.
class OnboardingHeading extends StatelessWidget {
  const OnboardingHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.suffix,
  });

  final String title;
  final String subtitle;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final titleStyle = OnboardingLayout.title(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              text: title,
              children: [
                if (suffix != null)
                  TextSpan(
                    text: ' $suffix',
                    style: titleStyle.copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            style: titleStyle,
          ),
        ),
        const SizedBox(height: AppOnboardingTokens.headingGap),
        Text(
          subtitle,
          style: AppTextStyles.bodyLg.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Full-width 56 px pill in the accent colour.
class OnboardingPrimaryButton extends StatelessWidget {
  const OnboardingPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppOnboardingTokens.primaryHeight,
        minWidth: double.infinity,
      ),
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.primary,
          disabledForegroundColor: scheme.onPrimary,
          shape: const StadiumBorder(),
          textStyle: AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.md),
        ),
        child: loading
            ? SizedBox.square(
                dimension: AppSizing.iconSm,
                child: CircularProgressIndicator(
                  strokeWidth: AppSizing.strokeWidth,
                  color: scheme.onPrimary,
                ),
              )
            : Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Full-width 48 px pill on `surface2`.
class OnboardingSecondaryButton extends StatelessWidget {
  const OnboardingSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppOnboardingTokens.secondaryHeight,
        minWidth: double.infinity,
      ),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: context.semanticColors.surface2,
          foregroundColor: context.colorScheme.onSurface,
          shape: const StadiumBorder(),
          textStyle: AppTextStyles.labelMd,
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// 44 px borderless text action in `onSurfaceVariant` ("Skip for now").
class OnboardingTextAction extends StatelessWidget {
  const OnboardingTextAction({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppOnboardingTokens.textButtonHeight,
        minWidth: double.infinity,
      ),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: context.colorScheme.onSurfaceVariant,
          textStyle: AppTextStyles.labelMd,
          shape: const StadiumBorder(),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// White card with a hairline border.
class OnboardingCard extends StatelessWidget {
  const OnboardingCard({
    super.key,
    required this.child,
    this.radius = AppOnboardingTokens.cardRadius,
    this.padding = AppOnboardingTokens.cardPadding,
    this.borderColor,
    this.borderWidth = AppSizing.divider,
  });

  final Widget child;
  final double radius;
  final double padding;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? context.semanticColors.line,
          width: borderWidth,
        ),
      ),
      child: child,
    );
  }
}

/// Field label (14 / 600).
class OnboardingLabel extends StatelessWidget {
  const OnboardingLabel(this.text, {super.key, this.size = AppFontSizes.sm});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.labelMd.copyWith(
        fontSize: size,
        color: context.colorScheme.onSurface,
      ),
    );
  }
}

/// Uppercase section eyebrow (13 / 600, tracked).
class OnboardingEyebrow extends StatelessWidget {
  const OnboardingEyebrow(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTextStyles.overline.copyWith(
        color: context.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Bordered text input that owns its controller. [value] seeds the field
/// and is re-applied only when it changes from outside (e.g. a unit switch).
class OnboardingTextInput extends StatefulWidget {
  const OnboardingTextInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.hint,
    this.semanticLabel,
    this.keyboardType,
    this.inputFormatters,
    this.textAlign = TextAlign.start,
    this.height = AppOnboardingTokens.fieldHeight,
    this.radius = AppOnboardingTokens.fieldRadius,
    this.fillColor,
    this.style,
    this.maxLines = 1,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? hint;
  final String? semanticLabel;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;
  final double height;
  final double radius;
  final Color? fillColor;
  final TextStyle? style;
  final int maxLines;
  final int? maxLength;
  final TextCapitalization textCapitalization;

  @override
  State<OnboardingTextInput> createState() => _OnboardingTextInputState();
}

class _OnboardingTextInputState extends State<OnboardingTextInput> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  final FocusNode _focusNode = FocusNode();

  @override
  void didUpdateWidget(OnboardingTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = _controller.text;
    if (widget.value == oldWidget.value || widget.value == current) return;
    // Never rewrite what the user is typing.
    if (_focusNode.hasFocus) return;
    // Numeric fields round-trip through canonical units: keep what the user
    // is typing ("70." or "70.0") when it already means the new value.
    final typed = double.tryParse(current);
    final incoming = double.tryParse(widget.value);
    if (typed != null &&
        incoming != null &&
        (typed - incoming).abs() < _sameValueTolerance) {
      return;
    }
    if (current.trim().isEmpty && widget.value.isEmpty) return;
    _controller.text = widget.value;
  }

  static const _sameValueTolerance = 0.05;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      borderSide: BorderSide(color: context.semanticColors.line),
    );
    final style =
        widget.style ?? AppTextStyles.bodyLg.copyWith(color: scheme.onSurface);
    final multiline = widget.maxLines > 1;
    final field = TextField(
      controller: _controller,
      focusNode: _focusNode,
      onChanged: widget.onChanged,
      onTapOutside: (_) => _focusNode.unfocus(),
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      textAlign: widget.textAlign,
      textCapitalization: widget.textCapitalization,
      maxLines: widget.maxLines,
      minLines: multiline ? widget.maxLines : null,
      maxLength: widget.maxLength,
      style: style,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: style.copyWith(color: scheme.onSurfaceVariant),
        filled: true,
        fillColor: widget.fillColor ?? scheme.surfaceContainerLowest,
        counterText: '',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.roomy,
          vertical: multiline ? AppSpacing.controlGap : AppSpacing.roomy,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(
            color: context.semanticColors.blueText,
            width: AppOnboardingTokens.selectedBorder,
          ),
        ),
      ),
    );
    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      child: multiline
          ? field
          : ConstrainedBox(
              constraints: BoxConstraints(minHeight: widget.height),
              child: Center(child: field),
            ),
    );
  }
}

/// A tappable tile that flips between a selected and an unselected look.
/// Used for day letters, session lengths, unit choices and areas.
class OnboardingToggleTile extends StatelessWidget {
  const OnboardingToggleTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.style,
    this.height = AppOnboardingTokens.fieldHeight,
    this.radius = AppOnboardingTokens.fieldRadius,
    this.textStyle,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final OnboardingToggleStyle style;
  final double height;
  final double radius;
  final TextStyle? textStyle;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = context.semanticColors;
    final (Color bg, Color fg, BorderSide side) = switch ((style, selected)) {
      (OnboardingToggleStyle.accent, true) => (
        scheme.primary,
        scheme.onPrimary,
        BorderSide.none,
      ),
      (OnboardingToggleStyle.accent, false) => (
        colors.surface2,
        scheme.onSurface,
        BorderSide.none,
      ),
      (OnboardingToggleStyle.ink, true) => (
        scheme.onSurface,
        scheme.surface,
        BorderSide.none,
      ),
      (OnboardingToggleStyle.ember, true) => (
        colors.ember,
        scheme.surfaceContainerLowest,
        BorderSide.none,
      ),
      (OnboardingToggleStyle.outline, true) => (
        scheme.surfaceContainerLowest,
        scheme.onSurface,
        BorderSide(
          color: colors.blueText,
          width: AppOnboardingTokens.selectedBorder,
        ),
      ),
      (_, false) => (
        scheme.surfaceContainerLowest,
        scheme.onSurface,
        BorderSide(color: colors.line),
      ),
    };
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: side,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
            onTap();
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: (textStyle ?? AppTextStyles.labelMd).copyWith(
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Selected/unselected treatments used by [OnboardingToggleTile].
enum OnboardingToggleStyle {
  /// Accent fill when on, `surface2` when off (training days).
  accent,

  /// Ink fill when on, outlined card when off (session length).
  ink,

  /// Ember fill when on (areas to protect).
  ember,

  /// Accent outline when on (unit choice).
  outline,
}

/// Round check badge: filled accent with a check when [selected], an empty
/// ring otherwise.
class OnboardingCheckDot extends StatelessWidget {
  const OnboardingCheckDot({
    super.key,
    required this.selected,
    this.size = AppOnboardingTokens.checkSize,
    this.glyph = AppOnboardingTokens.checkGlyph,
    this.showRing = true,
  });

  final bool selected;
  final double size;
  final double glyph;
  final bool showRing;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? colors.blueText : Colors.transparent,
        border: selected || !showRing
            ? null
            : Border.all(
                color: colors.line,
                width: AppOnboardingTokens.radioBorder,
              ),
      ),
      child: selected
          ? Center(
              child: SvgPicture.asset(
                OutlinedSvgAssets.checkBold,
                width: glyph,
                height: glyph,
                colorFilter: ColorFilter.mode(
                  context.colorScheme.surfaceContainerLowest,
                  BlendMode.srcIn,
                ),
              ),
            )
          : null,
    );
  }
}

/// Square icon well used by goal, benefit and equipment tiles.
class OnboardingIconWell extends StatelessWidget {
  const OnboardingIconWell({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    this.size = AppOnboardingTokens.optionIcon,
    this.radius = AppOnboardingTokens.optionIconRadius,
    this.glyph = AppOnboardingTokens.optionGlyph,
  });

  final String icon;
  final Color background;
  final Color foreground;
  final double size;
  final double radius;
  final double glyph;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: SvgPicture.asset(
          icon,
          width: glyph,
          height: glyph,
          colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
        ),
      ),
    );
  }
}
