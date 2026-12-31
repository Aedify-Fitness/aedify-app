import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// A labelled form section with an optional problem line under it.
class GenerationSection extends StatelessWidget {
  const GenerationSection({
    super.key,
    required this.label,
    required this.child,
    this.suffix,
    this.problem,
  });

  final String label;
  final String? suffix;
  final String? problem;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProgrammeFieldLabel(label, suffix: suffix),
        AppWhiteSpace.hSm,
        child,
        if (problem != null) ...[
          AppWhiteSpace.hXs,
          Semantics(
            liveRegion: true,
            child: Text(
              problem!,
              style: AppTextStyles.labelSm.copyWith(
                color: context.colorScheme.error,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Wrapping pills. Several may be selected unless [exclusive].
class GenerationChips<T> extends StatelessWidget {
  const GenerationChips({
    super.key,
    required this.choices,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.keyPrefix,
    this.exclusive = false,
    this.isEnabled,
  });

  final Iterable<T> choices;
  final String Function(T choice) label;
  final bool Function(T choice) isSelected;
  final ValueChanged<T> onTap;

  /// Each pill gets `ValueKey('${keyPrefix}_<label>')`.
  final String keyPrefix;
  final bool exclusive;
  final bool Function(T choice)? isEnabled;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    children: [
      for (final choice in choices)
        ProgrammeChoiceChip(
          key: ValueKey('${keyPrefix}_${label(choice)}'),
          label: label(choice),
          selected: isSelected(choice),
          exclusive: exclusive,
          onTap: isEnabled?.call(choice) ?? true ? () => onTap(choice) : null,
        ),
    ],
  );
}

/// A soft iris note with an icon and an optional action.
class GenerationNote extends StatelessWidget {
  const GenerationNote({
    super.key,
    required this.text,
    this.icon = OutlinedSvgAssets.infoNote,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final String icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.roomy),
      decoration: BoxDecoration(
        color: colors.irisSoft,
        borderRadius: BorderRadius.circular(AppOnboardingTokens.noteRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: SvgPicture.asset(
              icon,
              width: AppOnboardingTokens.noteIcon,
              height: AppOnboardingTokens.noteIcon,
              colorFilter: ColorFilter.mode(colors.iris, BlendMode.srcIn),
            ),
          ),
          AppWhiteSpace.wControlGap,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: AppTextStyles.bodySm.copyWith(
                    color: context.colorScheme.onSurface,
                  ),
                ),
                if (actionLabel != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.blueText,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(
                        AppSizing.minTouchTarget,
                        AppSizing.minTouchTarget,
                      ),
                      textStyle: AppTextStyles.labelMd,
                    ),
                    child: Text(actionLabel!),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Label, value and − / + buttons on one row; stacks at large text.
class GenerationStepper extends StatelessWidget {
  const GenerationStepper({
    super.key,
    required this.id,
    required this.label,
    required this.value,
    required this.lessLabel,
    required this.moreLabel,
    required this.onLess,
    required this.onMore,
  });

  /// Buttons get `ValueKey('${id}_less')` and `ValueKey('${id}_more')`.
  final String id;
  final String label;
  final String value;
  final String lessLabel;
  final String moreLabel;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final text = Text(
      label,
      style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProgrammeRoundButton(
          key: ValueKey('${id}_less'),
          plus: false,
          tooltip: '$label: $lessLabel',
          onPressed: onLess,
        ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppProgrammeV2Tokens.stepperValue + AppSpacing.md,
            ),
            child: Semantics(
              liveRegion: true,
              child: Text(
                value,
                textAlign: TextAlign.center,
                style: AppTextStyles.titleMd.copyWith(
                  fontFamily: AppTextStyles.interTight,
                  color: cs.onSurface,
                ),
              ),
            ),
          ),
        ),
        ProgrammeRoundButton(
          key: ValueKey('${id}_more'),
          plus: true,
          tooltip: '$label: $moreLabel',
          onPressed: onMore,
        ),
      ],
    );
    return ProgrammeTextScale.isLarge(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [text, AppWhiteSpace.hXs, controls],
          )
        : Row(
            children: [
              Expanded(child: text),
              controls,
            ],
          );
  }
}
