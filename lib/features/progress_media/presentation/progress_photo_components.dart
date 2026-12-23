import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

abstract final class ProgressPhotoLabels {
  static const poses = [
    ProgressMediaPose.front,
    ProgressMediaPose.back,
    ProgressMediaPose.leftSide,
    ProgressMediaPose.rightSide,
  ];
  static String pose(ProgressMediaPose pose) => switch (pose) {
    ProgressMediaPose.front => AppStrings.bodymapFront,
    ProgressMediaPose.back => AppStrings.bodymapBack,
    ProgressMediaPose.leftSide => AppStrings.progressPhotoLeft,
    ProgressMediaPose.rightSide => AppStrings.progressPhotoRight,
    _ => AppStrings.progressPhotoRecovered,
  };
}

class ProgressPhotoIcon extends StatelessWidget {
  const ProgressPhotoIcon(this.asset, {super.key});
  final String asset;
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    asset,
    width: AppSizing.iconMd,
    height: AppSizing.iconMd,
    colorFilter: ColorFilter.mode(
      context.colorScheme.onSurfaceVariant,
      BlendMode.srcIn,
    ),
  );
}

class ProgressPhotoPanel extends StatelessWidget {
  const ProgressPhotoPanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    // Narrow phones keep a tighter inset so embedded video controls, which
    // have fixed-width parts, still fit beside the 20 px screen margin.
    padding: EdgeInsets.symmetric(
      horizontal:
          MediaQuery.sizeOf(context).width <
              AppProgressPhotoTokens.twoColumnsMinWidth
          ? AppSpacing.controlGap
          : AppSpacing.md,
      vertical: AppSpacing.md,
    ),
    decoration: BoxDecoration(
      color: context.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.lg),
    ),
    child: child,
  );
}

/// Where a photo or video comes from (design `ShPhotoSource`). Returns the
/// chosen source; [onRemove] adds a remove row for media already added.
abstract final class ProgressPhotoSourceSheet {
  static Future<ProgressMediaSource?> show(
    BuildContext context, {
    bool recovered = false,
    bool video = false,
    ProgressMediaPose? pose,
    bool replacing = false,
    VoidCallback? onRemove,
  }) {
    final poseLabel = pose == null ? null : ProgressPhotoLabels.pose(pose);
    final title = recovered
        ? (video
              ? AppStrings.progressVideoRecoveredSource
              : AppStrings.progressPhotoRecoveredSource)
        : video
        ? (replacing
              ? AppStrings.progressVideoReplace
              : ProgressCheckinStrings.addVideo)
        : poseLabel == null
        ? AppStrings.progressPhotoSource
        : replacing
        ? ProgressCheckinStrings.photoTitle(poseLabel)
        : ProgressCheckinStrings.addPhoto(poseLabel);
    return AppSheetPanel.show<ProgressMediaSource>(
      context,
      Builder(
        builder: (context) => AppSheetPanel(
          title: title,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProgressOptionRow(
                  key: const ValueKey('photo_source_camera'),
                  asset: video
                      ? OutlinedSvgAssets.videoCamera
                      : OutlinedSvgAssets.camera,
                  title: video
                      ? ProgressCheckinStrings.recordVideo
                      : ProgressCheckinStrings.takePhoto,
                  subtitle: ProgressCheckinStrings.opensCamera,
                  onTap: () => context.pop(ProgressMediaSource.camera),
                ),
                ProgressOptionRow(
                  key: const ValueKey('photo_source_gallery'),
                  asset: OutlinedSvgAssets.photo,
                  title: ProgressCheckinStrings.chooseLibrary,
                  subtitle: video
                      ? ProgressCheckinStrings.libraryVideoHint
                      : ProgressCheckinStrings.libraryPhotoHint,
                  onTap: () => context.pop(ProgressMediaSource.gallery),
                ),
                if (onRemove != null)
                  ProgressOptionRow(
                    key: const ValueKey('photo_source_remove'),
                    asset: OutlinedSvgAssets.trash,
                    title: video
                        ? AppStrings.progressVideoRemove
                        : AppStrings.progressPhotoRemove,
                    destructive: true,
                    onTap: () {
                      context.pop();
                      onRemove();
                    },
                  ),
              ],
            ),
            if (!video && !recovered) const _PoseTip(),
          ],
        ),
      ),
    );
  }
}

class ProgressOptionRow extends StatelessWidget {
  const ProgressOptionRow({
    super.key,
    required this.asset,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final String asset;
  final String title;
  final String? subtitle;
  final bool destructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final ink = destructive ? semantic.ember : cs.onSurface;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSizing.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppWorkoutSheetTokens.optionHorizontal,
            vertical: AppWorkoutSheetTokens.optionVertical,
          ),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: semantic.line)),
          ),
          child: Row(
            children: [
              Container(
                width: AppWorkoutSheetTokens.optionIconTile,
                height: AppWorkoutSheetTokens.optionIconTile,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: destructive ? semantic.emberSoft : semantic.surface2,
                  borderRadius: BorderRadius.circular(
                    AppWorkoutSheetTokens.optionIconRadius,
                  ),
                ),
                child: SvgPicture.asset(
                  asset,
                  width: AppWorkoutSheetTokens.optionIcon,
                  height: AppWorkoutSheetTokens.optionIcon,
                  colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
                ),
              ),
              const SizedBox(width: AppWorkoutSheetTokens.optionGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.body,
                        color: ink,
                      ),
                    ),
                    if (subtitle != null) ...[
                      AppWhiteSpace.hXxs,
                      Text(
                        subtitle!,
                        style: AppTextStyles.bodySm.copyWith(
                          fontSize: AppFontSizes.sm,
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
    );
  }
}

class _PoseTip extends StatelessWidget {
  const _PoseTip();

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      padding: const EdgeInsets.all(AppCaptureTokens.tipPadding),
      decoration: BoxDecoration(
        color: semantic.irisSoft,
        borderRadius: BorderRadius.circular(AppCaptureTokens.tipRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            OutlinedSvgAssets.lightBulb,
            width: AppWorkoutSheetTokens.optionIcon,
            height: AppWorkoutSheetTokens.optionIcon,
            colorFilter: ColorFilter.mode(semantic.iris, BlendMode.srcIn),
          ),
          AppWhiteSpace.wControlGap,
          Expanded(
            child: Text(
              ProgressCheckinStrings.poseTip,
              style: AppTextStyles.bodySm.copyWith(
                fontSize: AppFontSizes.sm,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
