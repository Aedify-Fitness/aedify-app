import 'package:aedify/features/exercise_library/domain/exercise_detail_video_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_video_playback_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_view_choice.dart';
import 'package:aedify/features/exercise_library/exercise_detail_strings.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_video_card.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/domain/exercise_video_angle.dart';
import 'package:aedify/shared/domain/exercise_video_gender.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_durations.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ExerciseVideoSection extends StatefulWidget {
  const ExerciseVideoSection({
    super.key,
    required this.videos,
    required this.onRetry,
    required this.failureStates,
    this.choice,
    this.onChoice,
  });

  final List<ExerciseDetailVideoViewData> videos;
  final VoidCallback onRetry;
  final Map<String, ExerciseVideoPlaybackState> failureStates;

  /// The preferred demonstrator and angle; the closest video shows first.
  final ExerciseViewChoice? choice;

  /// Called when the user picks another demonstrator or angle.
  final ValueChanged<ExerciseViewChoice>? onChoice;

  @override
  State<ExerciseVideoSection> createState() => _ExerciseVideoSectionState();
}

class _ExerciseVideoSectionState extends State<ExerciseVideoSection> {
  late int _page = _closest(widget.choice);
  late final PageController _controller = PageController(initialPage: _page);

  /// The best match for [choice]: both, else the gender (or, with
  /// [angleFirst], the angle), else the first video.
  int _closest(ExerciseViewChoice? choice, {bool angleFirst = false}) {
    if (choice == null) return 0;
    var best = 0;
    var bestScore = -1;
    for (final (index, video) in widget.videos.indexed) {
      final score =
          (video.gender == choice.gender ? (angleFirst ? 1 : 2) : 0) +
          (video.angle == choice.angle ? (angleFirst ? 2 : 1) : 0);
      if (score > bestScore) {
        best = index;
        bestScore = score;
      }
    }
    return best;
  }

  @override
  void didUpdateWidget(ExerciseVideoSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previousUrl = _page < oldWidget.videos.length
        ? oldWidget.videos[_page].url
        : null;
    final matchingPage = widget.videos.indexWhere(
      (video) => video.url == previousUrl,
    );
    final current = matchingPage < 0 ? null : widget.videos[matchingPage];
    final choice = widget.choice;
    final chosenElsewhere =
        choice != oldWidget.choice &&
        choice != null &&
        (current?.gender != choice.gender || current?.angle != choice.angle);
    final nextPage = current == null || chosenElsewhere
        ? _closest(choice)
        : matchingPage;
    if (nextPage != _page) _jumpTo(nextPage);
  }

  void _jumpTo(int page) {
    _page = page;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasClients) _controller.jumpToPage(_page);
    });
  }

  void _choose({ExerciseVideoGender? gender, ExerciseVideoAngle? angle}) {
    final video = widget.videos[_page];
    final page = _closest(
      ExerciseViewChoice(
        gender: gender ?? video.gender ?? ExerciseVideoGender.unknown,
        angle: angle ?? video.angle ?? ExerciseVideoAngle.other,
      ),
      angleFirst: angle != null,
    );
    if (page != _page) setState(() => _jumpTo(page));
    _report(page);
  }

  void _report(int page) {
    final video = widget.videos[page];
    final gender = video.gender;
    if (gender == null || gender == ExerciseVideoGender.unknown) return;
    widget.onChoice?.call(
      ExerciseViewChoice(
        gender: gender,
        angle: video.angle ?? ExerciseVideoAngle.front,
      ),
    );
  }

  void _onPageChanged(int page) {
    if (page == _page) return;
    setState(() => _page = page);
    _report(page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showPage(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: AppDurations.navigationSelection,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.videos.isEmpty) {
      return const _NoVideoPreview(
        key: Key('exercise_detail_video_empty_state'),
      );
    }

    final video = widget.videos[_page];
    final state =
        widget.failureStates[video.url] ?? ExerciseVideoPlaybackState.idle;

    return Semantics(
      container: true,
      label: AppStrings.exerciseVideos,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _VideoToggles(videos: widget.videos, current: video, onPick: _choose),
          AspectRatio(
            key: const Key('exercise_video_carousel'),
            aspectRatio: AppExerciseDetailTokens.mediaAspectRatio,
            child: PageView.builder(
              controller: _controller,
              allowImplicitScrolling: true,
              itemCount: widget.videos.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) {
                final item = widget.videos[index];
                return ExerciseVideoCard(
                  key: ValueKey<String>('exercise_video_${item.url}'),
                  video: item,
                  playbackState:
                      widget.failureStates[item.url] ??
                      ExerciseVideoPlaybackState.idle,
                  onRetry: widget.onRetry,
                  showDetails: false,
                );
              },
            ),
          ),
          AppWhiteSpace.hControlGap,
          ExerciseVideoCaption(
            video: video,
            playbackState: state,
            onRetry: widget.onRetry,
          ),
          if (widget.videos.length > 1) ...[
            AppWhiteSpace.hSm,
            _VideoPageControls(
              page: _page,
              count: widget.videos.length,
              onPrevious: _page > 0 ? () => _showPage(_page - 1) : null,
              onNext: _page < widget.videos.length - 1
                  ? () => _showPage(_page + 1)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

/// Male/female and front/side switches; each shows only when the exercise
/// has both.
class _VideoToggles extends StatelessWidget {
  const _VideoToggles({
    required this.videos,
    required this.current,
    required this.onPick,
  });

  final List<ExerciseDetailVideoViewData> videos;
  final ExerciseDetailVideoViewData current;
  final void Function({ExerciseVideoGender? gender, ExerciseVideoAngle? angle})
  onPick;

  static const _genders = [
    ExerciseVideoGender.male,
    ExerciseVideoGender.female,
  ];
  static const _angles = [ExerciseVideoAngle.front, ExerciseVideoAngle.side];

  @override
  Widget build(BuildContext context) {
    final toggles = [
      if (_genders.every((g) => videos.any((v) => v.gender == g)))
        Semantics(
          container: true,
          label: ExerciseDetailStrings.demonstrator,
          child: AppSegmentedTabs(
            keyPrefix: 'exercise_video_gender',
            labels: const [
              ExerciseDetailStrings.male,
              ExerciseDetailStrings.female,
            ],
            selectedIndex: _genders.indexWhere((g) => g == current.gender),
            onSelected: (index) => onPick(gender: _genders[index]),
          ),
        ),
      if (_angles.every((a) => videos.any((v) => v.angle == a)))
        Semantics(
          container: true,
          label: ExerciseDetailStrings.cameraAngle,
          child: AppSegmentedTabs(
            keyPrefix: 'exercise_video_angle',
            labels: const [
              ExerciseDetailStrings.front,
              ExerciseDetailStrings.side,
            ],
            selectedIndex: _angles.indexWhere((a) => a == current.angle),
            onSelected: (index) => onPick(angle: _angles[index]),
          ),
        ),
    ];
    if (toggles.isEmpty) return const SizedBox.shrink();
    final stacked =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
        AppFontSizes.sm * AppExerciseDetailTokens.largeTextBreakpoint;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.controlGap),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, toggle) in toggles.indexed) ...[
                  if (index > 0) AppWhiteSpace.hSm,
                  toggle,
                ],
              ],
            )
          : Row(
              children: [
                for (final (index, toggle) in toggles.indexed) ...[
                  if (index > 0) AppWhiteSpace.wSm,
                  Expanded(child: toggle),
                ],
              ],
            ),
    );
  }
}

class _VideoPageControls extends StatelessWidget {
  const _VideoPageControls({
    required this.page,
    required this.count,
    required this.onPrevious,
    required this.onNext,
  });

  final int page;
  final int count;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.brightnessOf(context) == Brightness.dark
        ? AppTextStylesDark.labelSm
        : AppTextStyles.labelSm;
    return Row(
      children: [
        _VideoPageButton(
          tooltip: AppStrings.exercisePreviousVideo,
          iconAsset: OutlinedSvgAssets.chevronLeft,
          onPressed: onPrevious,
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              AppStrings.exerciseVideoPosition(page + 1, count),
              textAlign: TextAlign.center,
              style: labelStyle.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        _VideoPageButton(
          tooltip: AppStrings.exerciseNextVideo,
          iconAsset: OutlinedSvgAssets.chevronRight,
          onPressed: onNext,
        ),
      ],
    );
  }
}

class _VideoPageButton extends StatelessWidget {
  const _VideoPageButton({
    required this.tooltip,
    required this.iconAsset,
    required this.onPressed,
  });

  final String tooltip;
  final String iconAsset;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppExerciseDetailTokens.controlSize),
        backgroundColor: context.colorScheme.surfaceContainerLow,
        disabledBackgroundColor: context.colorScheme.surfaceContainerLow,
        foregroundColor: context.colorScheme.onSurface,
        disabledForegroundColor: context.colorScheme.outline,
      ),
      icon: SvgPicture.asset(
        iconAsset,
        width: AppSizing.iconXs,
        height: AppSizing.iconXs,
        excludeFromSemantics: true,
        matchTextDirection: true,
        colorFilter: ColorFilter.mode(
          onPressed == null
              ? context.colorScheme.outline
              : context.colorScheme.onSurface,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}

class _NoVideoPreview extends StatelessWidget {
  const _NoVideoPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final bodyStyle = Theme.brightnessOf(context) == Brightness.dark
        ? AppTextStylesDark.bodySm
        : AppTextStyles.bodySm;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            OutlinedSvgAssets.videoCameraSlash,
            width: AppSizing.iconXxl,
            height: AppSizing.iconXxl,
            excludeFromSemantics: true,
            colorFilter: ColorFilter.mode(
              context.colorScheme.onSurfaceVariant,
              BlendMode.srcIn,
            ),
          ),
          AppWhiteSpace.hMd,
          Text(
            AppStrings.noExerciseVideos,
            textAlign: TextAlign.center,
            style: bodyStyle.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
