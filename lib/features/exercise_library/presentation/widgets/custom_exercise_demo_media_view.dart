import 'dart:async';
import 'dart:io';

import 'package:aedify/features/exercise_library/application/custom_exercise_media_providers.dart';
import 'package:aedify/features/exercise_library/custom_exercise_strings.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:video_player/video_player.dart';

/// Shows a custom exercise's on-device demo photo, or its video with a play
/// button. Fills its parent; a missing file shows [placeholder].
class CustomExerciseDemoMediaView extends ConsumerWidget {
  const CustomExerciseDemoMediaView({
    super.key,
    required this.media,
    required this.placeholder,
  });

  final CustomExerciseDemoMedia media;
  final Widget placeholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(CustomExerciseMediaProviders.file(media));
    return file.when(
      loading: () => placeholder,
      error: (_, _) => placeholder,
      data: (file) {
        if (file == null) return placeholder;
        return media.type == DemoMediaType.photo
            ? Image.file(
                file,
                key: const ValueKey('custom_exercise_demo_photo'),
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, _, _) => placeholder,
              )
            : _DemoVideo(key: ValueKey(file.path), file: file);
      },
    );
  }
}

class _DemoVideo extends StatefulWidget {
  const _DemoVideo({super.key, required this.file});

  final File file;

  @override
  State<_DemoVideo> createState() => _DemoVideoState();
}

class _DemoVideoState extends State<_DemoVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;

  Future<void> _toggle() async {
    final controller = _controller;
    if (controller == null) {
      final created = VideoPlayerController.file(widget.file);
      try {
        await created.initialize();
        await created.setLooping(true);
        if (!mounted) {
          await created.dispose();
          return;
        }
        setState(() => _controller = created);
        await created.play();
      } on Object {
        await created.dispose();
        if (mounted) setState(() => _failed = true);
      }
      return;
    }
    controller.value.isPlaying
        ? await controller.pause()
        : await controller.play();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final playing = controller?.value.isPlaying ?? false;
    return Semantics(
      button: true,
      label: CustomExerciseStrings.demoVideo,
      child: InkWell(
        key: const ValueKey('custom_exercise_demo_video'),
        onTap: _failed ? null : _toggle,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (controller != null)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: controller.value.size.width,
                  height: controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              ),
            if (!playing)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      _failed
                          ? OutlinedSvgAssets.videoCameraSlash
                          : OutlinedSvgAssets.playCircle,
                      width: AppCustomExerciseEditorTokens.demoPlayIcon,
                      height: AppCustomExerciseEditorTokens.demoPlayIcon,
                      colorFilter: ColorFilter.mode(
                        context.colorScheme.onSurface,
                        BlendMode.srcIn,
                      ),
                    ),
                    if (controller == null) ...[
                      AppWhiteSpace.hXs,
                      Text(
                        CustomExerciseStrings.demoVideo,
                        style: AppTextStyles.labelSm.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
