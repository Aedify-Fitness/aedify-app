import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// On/off row on a tinted card: a label, an optional line under it and a
/// switch. The whole card toggles and reads as one switch.
class AppSwitchCard extends StatelessWidget {
  const AppSwitchCard({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return MergeSemantics(
      child: Material(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.input + AppRadius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.roomy,
            ),
            child: Row(
              children: [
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
                      if (subtitle != null) ...[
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
                AppWhiteSpace.wControlGap,
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
