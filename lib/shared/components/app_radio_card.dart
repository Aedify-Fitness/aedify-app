import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// One choice in a single-choice list: a radio dot, a label and an
/// optional subtitle, on a card outlined in the accent when selected.
class AppRadioCard extends StatelessWidget {
  const AppRadioCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final accent = context.semanticColors.blueText;
    final line = context.semanticColors.line;
    final radius = BorderRadius.circular(AppRadioCardTokens.radius);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? accent : line,
            width: selected
                ? AppRadioCardTokens.borderSelected
                : AppRadioCardTokens.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppRadioCardTokens.padding),
              child: Row(
                children: [
                  Container(
                    width: AppRadioCardTokens.dot,
                    height: AppRadioCardTokens.dot,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? accent : line,
                        width: selected
                            ? AppRadioCardTokens.dotSelected
                            : AppRadioCardTokens.dotBorder,
                      ),
                    ),
                  ),
                  AppWhiteSpace.wControlGap,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: AppTextStyles.labelMd.copyWith(
                            fontSize: AppFontSizes.body,
                            color: cs.onSurface,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          AppWhiteSpace.hXxs,
                          Text(
                            subtitle!,
                            style: AppTextStyles.bodySm.copyWith(
                              fontSize: AppFontSizes.label,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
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
