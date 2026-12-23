import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/domain/progress_video_draft.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_widgets.dart';
import 'package:aedify/shared/components/app_radio_card.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Where a recovered video goes.
enum ProgressRecoveredChoice { latest, current, delete }

/// "A video was recovered" (design `ShVideoRecovered`): add it to the
/// latest check-in (only offered when that one has no video), to this new
/// check-in, or delete it.
class ProgressRecoveredVideoSheet extends StatefulWidget {
  const ProgressRecoveredVideoSheet({
    super.key,
    required this.video,
    required this.latest,
  });

  final PreparedProgressVideo video;
  final ProgressMediaSession? latest;

  static Future<ProgressRecoveredChoice?> show(
    BuildContext context, {
    required PreparedProgressVideo video,
    required ProgressMediaSession? latest,
  }) => AppSheetPanel.show<ProgressRecoveredChoice>(
    context,
    ProgressRecoveredVideoSheet(video: video, latest: latest),
  );

  @override
  State<ProgressRecoveredVideoSheet> createState() =>
      _ProgressRecoveredVideoSheetState();
}

class _ProgressRecoveredVideoSheetState
    extends State<ProgressRecoveredVideoSheet> {
  late ProgressRecoveredChoice _choice = widget.latest == null
      ? ProgressRecoveredChoice.current
      : ProgressRecoveredChoice.latest;

  @override
  Widget build(BuildContext context) {
    final latest = widget.latest;
    final cs = context.colorScheme;
    return AppSheetPanel(
      title: AppStrings.progressVideoRecovered,
      subtitle: ProgressRecoveredStrings.stopped,
      children: [
        _Preview(video: widget.video),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.progressVideoRecoveredSource,
              style: AppTextStyles.labelMd.copyWith(
                fontSize: AppFontSizes.body,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final choice in ProgressRecoveredChoice.values)
              if (choice != ProgressRecoveredChoice.latest || latest != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppRadioCard(
                    key: ValueKey('recovered_${choice.name}'),
                    label: switch (choice) {
                      ProgressRecoveredChoice.latest =>
                        ProgressDetailStrings.title(
                          ProgressCheckinFormat.day(
                            latest!.capturedAt,
                            DateTime.now(),
                          ),
                        ),
                      ProgressRecoveredChoice.current =>
                        ProgressRecoveredStrings.newCheckin,
                      ProgressRecoveredChoice.delete =>
                        ProgressRecoveredStrings.delete,
                    },
                    selected: _choice == choice,
                    onTap: () => setState(() => _choice = choice),
                  ),
                ),
          ],
        ),
        FilledButton(
          key: const ValueKey('recovered_confirm'),
          style: AppPillButtons.primary(context).copyWith(
            minimumSize: const WidgetStatePropertyAll(
              Size.fromHeight(AppCaptureTokens.saveHeight),
            ),
          ),
          onPressed: () => context.pop(_choice),
          child: Text(
            _choice == ProgressRecoveredChoice.delete
                ? ProgressRecoveredStrings.deleteVideo
                : ProgressRecoveredStrings.attach,
          ),
        ),
      ],
    );
  }
}

/// The recovered video's first frame, or a placeholder.
class _Preview extends StatelessWidget {
  const _Preview({required this.video});

  final PreparedProgressVideo video;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final bytes = video.preview;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppCaptureTokens.cardRadius),
      child: AspectRatio(
        aspectRatio: AppRecoveredVideoTokens.aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: context.semanticColors.surface2),
            if (bytes != null)
              Image.memory(
                bytes,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    OutlinedSvgAssets.videoCamera,
                    width: AppCaptureTokens.tileIcon,
                    height: AppCaptureTokens.tileIcon,
                    colorFilter: ColorFilter.mode(
                      bytes == null ? cs.onSurfaceVariant : cs.surface,
                      BlendMode.srcIn,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    ProgressRecoveredStrings.preview,
                    style: AppTextStyles.labelMd.copyWith(
                      color: bytes == null ? cs.onSurfaceVariant : cs.surface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
