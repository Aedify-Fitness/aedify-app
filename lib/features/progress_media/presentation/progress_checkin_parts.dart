import 'package:intl/intl.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/progress_media/domain/progress_checkins.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/domain/progress_photo_draft.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/features/progress_media/presentation/progress_photo_components.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// One pose on the new check-in page: "Tap to add", or the photo with a
/// check and "Added".
class ProgressPoseTile extends StatelessWidget {
  const ProgressPoseTile({
    super.key,
    required this.pose,
    required this.photo,
    required this.busy,
    required this.onTap,
  });

  final ProgressMediaPose pose;
  final PreparedProgressPhoto? photo;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final label = ProgressPhotoLabels.pose(pose);
    final added = photo != null;
    final status = added
        ? ProgressCheckinStrings.added
        : ProgressCheckinStrings.tapToAdd;
    final radius = BorderRadius.circular(AppCaptureTokens.tileRadius);
    return Semantics(
      button: true,
      label: '$label, $status',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: AppCaptureTokens.tileAspectRatio,
        child: Material(
          color: added ? cs.surfaceContainerLowest : semantic.surface2,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: added
                ? BorderSide(
                    color: semantic.blueText,
                    width: AppCaptureTokens.tileBorder,
                  )
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('photo_choose_${pose.name}'),
            onTap: busy ? null : onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (added)
                  Image.memory(
                    photo!.preview,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: added
                      ? Align(
                          alignment: AlignmentDirectional.bottomStart,
                          child: _AddedBadge(label: label),
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _EmptyTileLabel(label: label),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyTileLabel extends StatelessWidget {
  const _EmptyTileLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final muted = context.colorScheme.onSurfaceVariant;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          OutlinedSvgAssets.camera,
          width: AppCaptureTokens.tileIcon,
          height: AppCaptureTokens.tileIcon,
          colorFilter: ColorFilter.mode(muted, BlendMode.srcIn),
        ),
        AppWhiteSpace.hSm,
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.labelMd.copyWith(
            fontSize: AppFontSizes.md,
            color: context.colorScheme.onSurface,
          ),
        ),
        Text(
          ProgressCheckinStrings.tapToAdd,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySm.copyWith(
            fontSize: AppFontSizes.xs,
            color: muted,
          ),
        ),
      ],
    );
  }
}

class _AddedBadge extends StatelessWidget {
  const _AddedBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            OutlinedSvgAssets.check,
            width: AppSizing.iconSm,
            height: AppSizing.iconSm,
            colorFilter: ColorFilter.mode(semantic.blueText, BlendMode.srcIn),
          ),
          AppWhiteSpace.wXs,
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelMd.copyWith(
                fontSize: AppFontSizes.xs,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Add all-sides video · Optional · plays muted".
class ProgressAddVideoRow extends StatelessWidget {
  const ProgressAddVideoRow({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppCaptureTokens.tileRadius),
        side: BorderSide(color: context.semanticColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('video_add'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppCaptureTokens.rowPadding,
          ),
          child: Row(
            children: [
              SvgPicture.asset(
                OutlinedSvgAssets.videoCamera,
                width: AppSizing.iconMd,
                height: AppSizing.iconMd,
                colorFilter: ColorFilter.mode(cs.onSurface, BlendMode.srcIn),
              ),
              AppWhiteSpace.wControlGap,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ProgressCheckinStrings.addVideo,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.body,
                        color: cs.onSurface,
                      ),
                    ),
                    AppWhiteSpace.hXxs,
                    Text(
                      ProgressCheckinStrings.videoHint,
                      style: AppTextStyles.bodySm.copyWith(
                        fontSize: AppFontSizes.sm,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled number field in "Measurements at check-in".
class ProgressMeasureField extends StatelessWidget {
  const ProgressMeasureField({
    super.key,
    required this.label,
    required this.controller,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppCaptureTokens.fieldRadius),
      borderSide: BorderSide(color: color),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySm.copyWith(
            fontSize: AppFontSizes.sm,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppCaptureTokens.fieldLabelGap),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          textInputAction: TextInputAction.next,
          onChanged: onChanged,
          style: AppTextStyles.bodyMd.copyWith(
            fontSize: AppFontSizes.body,
            color: cs.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: cs.surface,
            hintText: ProgressCheckinStrings.notMeasured,
            semanticCounterText: '',
            constraints: const BoxConstraints(
              minHeight: AppCaptureTokens.fieldHeight,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.controlGap,
              vertical: AppSpacing.controlGap,
            ),
            border: border(semantic.line),
            enabledBorder: border(semantic.line),
            disabledBorder: border(semantic.line),
            focusedBorder: border(semantic.blueText),
          ),
        ),
      ],
    );
  }
}

/// Labels for the check-in measurements, in the user's units.
abstract final class ProgressMeasureLabels {
  static String name(ProgressCheckinMeasure measure) => switch (measure) {
    ProgressCheckinMeasure.waist => AppStrings.progressWaist,
    ProgressCheckinMeasure.hips => AppStrings.progressHips,
    ProgressCheckinMeasure.leftArm => AppStrings.progressLeftArm,
    ProgressCheckinMeasure.rightArm => AppStrings.progressRightArm,
    ProgressCheckinMeasure.leftThigh => AppStrings.progressLeftThigh,
    ProgressCheckinMeasure.rightThigh => AppStrings.progressRightThigh,
  };
}

/// Names and formatted values for check-in measurements.
abstract final class ProgressCompareLabels {
  static String name(ProgressCompareMetric metric) => switch (metric) {
    ProgressCompareMetric.bodyweight => AppStrings.bodyweight,
    ProgressCompareMetric.waist => AppStrings.progressWaist,
    ProgressCompareMetric.chest => AppStrings.filterChest,
    ProgressCompareMetric.hips => AppStrings.progressHips,
    ProgressCompareMetric.leftArm => AppStrings.progressLeftArm,
    ProgressCompareMetric.rightArm => AppStrings.progressRightArm,
    ProgressCompareMetric.leftThigh => AppStrings.progressLeftThigh,
    ProgressCompareMetric.rightThigh => AppStrings.progressRightThigh,
  };

  static String unit(ProgressCompareMetric metric, PreferredUnit units) =>
      metric.isWeight ? units.weightUnit : units.heightUnit;

  /// The number alone, one decimal, in the user's units.
  static String number(
    ProgressCompareMetric metric,
    double canonical,
    PreferredUnit units,
  ) => NumberFormat('0.0').format(
    metric.isWeight
        ? units.toDisplayWeight(canonical)
        : units.toDisplayHeight(canonical),
  );

  static String value(
    ProgressCompareMetric metric,
    double canonical,
    PreferredUnit units,
  ) => '${number(metric, canonical, units)} ${unit(metric, units)}';

  /// Signed change ("+0.8", "−3.5", "0.0").
  static String change(
    ProgressCompareMetric metric,
    double canonical,
    PreferredUnit units,
  ) {
    final display = metric.isWeight
        ? units.toDisplayWeight(canonical)
        : units.toDisplayHeight(canonical);
    final rounded = double.parse(display.toStringAsFixed(1));
    final sign = rounded > 0
        ? '+'
        : rounded < 0
        ? '−'
        : '';
    return '$sign${NumberFormat('0.0').format(rounded.abs())}';
  }
}
