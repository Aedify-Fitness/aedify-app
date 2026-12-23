import 'package:aedify/features/progress_media/application/progress_gallery_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Two photos of one pose, one over the other: drag the handle to reveal
/// more of the earlier one (design `ProgCompare`).
class ProgressBeforeAfter extends StatefulWidget {
  const ProgressBeforeAfter({
    super.key,
    required this.before,
    required this.after,
    required this.beforeLabel,
    required this.afterLabel,
  });

  final ProgressMediaItem before;
  final ProgressMediaItem after;
  final String beforeLabel;
  final String afterLabel;

  @override
  State<ProgressBeforeAfter> createState() => _ProgressBeforeAfterState();
}

class _ProgressBeforeAfterState extends State<ProgressBeforeAfter> {
  double _split = AppBeforeAfterTokens.initialSplit;

  void _set(double value) => setState(
    () => _split = value.clamp(
      AppBeforeAfterTokens.minSplit,
      AppBeforeAfterTokens.maxSplit,
    ),
  );

  void _drag(Offset local, double width) {
    if (width > 0) _set(local.dx / width);
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_split * 100).round();
    return Semantics(
      slider: true,
      label: ProgressDetailStrings.dragToCompare,
      value: ProgressDetailStrings.sliderValue(percent),
      increasedValue: ProgressDetailStrings.sliderValue(
        ((_split + AppBeforeAfterTokens.step).clamp(0, 1) * 100).round(),
      ),
      decreasedValue: ProgressDetailStrings.sliderValue(
        ((_split - AppBeforeAfterTokens.step).clamp(0, 1) * 100).round(),
      ),
      onIncrease: () => _set(_split + AppBeforeAfterTokens.step),
      onDecrease: () => _set(_split - AppBeforeAfterTokens.step),
      child: Focus(
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
            return KeyEventResult.ignored;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _set(_split + AppBeforeAfterTokens.step);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _set(_split - AppBeforeAfterTokens.step);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppBeforeAfterTokens.radius),
          child: AspectRatio(
            aspectRatio: AppBeforeAfterTokens.aspectRatio,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return GestureDetector(
                  key: const ValueKey('compare_slider'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (d) => _drag(d.localPosition, width),
                  onTapDown: (d) => _drag(d.localPosition, width),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _Photo(item: widget.after),
                      ClipRect(
                        clipper: _LeftClipper(_split),
                        child: _Photo(item: widget.before),
                      ),
                      Positioned(
                        left: width * _split - AppBeforeAfterTokens.line / 2,
                        top: 0,
                        bottom: 0,
                        width: AppBeforeAfterTokens.line,
                        child: ColoredBox(
                          color: context.colorScheme.surfaceContainerLowest,
                        ),
                      ),
                      Positioned(
                        left: width * _split - AppBeforeAfterTokens.handle / 2,
                        top: 0,
                        bottom: 0,
                        width: AppBeforeAfterTokens.handle,
                        child: const Center(child: _Handle()),
                      ),
                      PositionedDirectional(
                        start: AppSpacing.sm,
                        bottom: AppSpacing.sm,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: width * AppBeforeAfterTokens.chipMaxWidth,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: _DateChip(widget.beforeLabel),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        end: AppSpacing.sm,
                        bottom: AppSpacing.sm,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: width * AppBeforeAfterTokens.chipMaxWidth,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: _DateChip(widget.afterLabel),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _LeftClipper extends CustomClipper<Rect> {
  const _LeftClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_LeftClipper oldClipper) => oldClipper.fraction != fraction;
}

class _Photo extends ConsumerWidget {
  const _Photo({required this.item});

  final ProgressMediaItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref
        .watch(ProgressGalleryProviders.imageProvider(item))
        .asData
        ?.value;
    return ColoredBox(
      color: context.semanticColors.surface2,
      child: bytes == null
          ? const SizedBox.expand()
          : Image.memory(
              bytes,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.expand(),
            ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Container(
    width: AppBeforeAfterTokens.handle,
    height: AppBeforeAfterTokens.handle,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.colorScheme.surfaceContainerLowest,
      shape: BoxShape.circle,
    ),
    child: SvgPicture.asset(
      OutlinedSvgAssets.arrowsRightLeft,
      width: AppSizing.iconSm,
      height: AppSizing.iconSm,
      colorFilter: ColorFilter.mode(
        context.colorScheme.onSurface,
        BlendMode.srcIn,
      ),
    ),
  );
}

class _DateChip extends StatelessWidget {
  const _DateChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: context.colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.full),
    ),
    child: Text(
      label,
      style: AppTextStyles.labelMd.copyWith(
        fontSize: AppFontSizes.xs,
        color: context.colorScheme.onSurface,
      ),
    ),
  );
}
