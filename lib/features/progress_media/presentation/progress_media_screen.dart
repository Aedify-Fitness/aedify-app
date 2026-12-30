import 'package:aedify/features/progress_media/presentation/progress_checkin_widgets.dart';
import 'package:aedify/features/progress_media/presentation/progress_recovered_video_sheet.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/components/app_text_field.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_parts.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/features/progress_media/application/progress_photo_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/domain/progress_photo_draft.dart';
import 'package:aedify/features/progress_media/presentation/progress_photo_components.dart';
import 'package:aedify/features/progress_media/presentation/progress_video_panel.dart';
import 'package:aedify/features/progress_media/presentation/progress_reminder_screen.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_button_styles.dart';
import 'package:aedify/shared/theme/app_durations.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProgressMediaScreen extends ConsumerStatefulWidget {
  const ProgressMediaScreen({super.key});
  @override
  ConsumerState<ProgressMediaScreen> createState() =>
      _ProgressMediaScreenState();
}

class _ProgressMediaScreenState extends ConsumerState<ProgressMediaScreen> {
  bool _allowPop = false;
  final _notes = TextEditingController();
  final _weight = TextEditingController();
  final _lengths = {
    for (final measure in ProgressCheckinMeasure.values)
      measure: TextEditingController(),
  };
  final _errorRegion = GlobalKey();
  bool _recoveryOffered = false;

  @override
  void initState() {
    super.initState();
    // Offer the recovered-video choice once, when it first appears.
    ref.listenManual(ProgressPhotoProviders.controllerProvider, (_, next) {
      if (_recoveryOffered || next.asData?.value.recoveredVideo == null) {
        return;
      }
      _recoveryOffered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _recoveredVideo();
      });
    }, fireImmediately: true);
  }

  /// Latest check-in, this new one, or delete (design `ShVideoRecovered`).
  Future<void> _recoveredVideo() async {
    final video = ref
        .read(ProgressPhotoProviders.controllerProvider)
        .asData
        ?.value
        .recoveredVideo;
    if (video == null) return;
    ProgressMediaSession? latest;
    try {
      latest = await ref.read(
        ProgressPhotoProviders.recoveryTargetProvider.future,
      );
    } catch (_) {
      latest = null;
    }
    if (!mounted) return;
    final choice = await ProgressRecoveredVideoSheet.show(
      context,
      video: video,
      latest: latest,
    );
    if (!mounted || choice == null) return;
    final controller = ref.read(
      ProgressPhotoProviders.controllerProvider.notifier,
    );
    switch (choice) {
      case ProgressRecoveredChoice.latest:
        if (await controller.attachRecoveredVideo(latest!.id) && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                ProgressRecoveredStrings.added(
                  ProgressDetailStrings.title(
                    ProgressCheckinFormat.day(
                      latest.capturedAt,
                      DateTime.now(),
                    ),
                  ),
                ),
              ),
            ),
          );
        }
      case ProgressRecoveredChoice.current:
        controller.assignRecoveredVideo(ProgressMediaSource.camera);
      case ProgressRecoveredChoice.delete:
        await controller.discardRecoveredVideo();
    }
    await _revealFailure();
  }

  @override
  void dispose() {
    _notes.dispose();
    _weight.dispose();
    for (final controller in _lengths.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _choose(ProgressMediaPose pose, {bool recovered = false}) async {
    final controller = ref.read(
      ProgressPhotoProviders.controllerProvider.notifier,
    );
    final added =
        !recovered &&
        (ref
                .read(ProgressPhotoProviders.controllerProvider)
                .asData
                ?.value
                .photos
                .containsKey(pose) ??
            false);
    final source = await ProgressPhotoSourceSheet.show(
      context,
      recovered: recovered,
      pose: recovered ? null : pose,
      replacing: added,
      onRemove: added ? () => controller.remove(pose) : null,
    );
    if (!mounted || source == null) return;
    if (recovered) {
      controller.assignRecovered(pose, source);
    } else {
      await controller.pick(pose, source);
      await _revealFailure();
    }
  }

  Future<void> _revealFailure() async {
    if (!mounted ||
        ref
                .read(ProgressPhotoProviders.controllerProvider)
                .asData
                ?.value
                .failure ==
            null) {
      return;
    }
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final target = _errorRegion.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppDurations.formFocus,
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _chooseVideo() async {
    final source = await ProgressPhotoSourceSheet.show(
      context,
      video: true,
      replacing:
          ref
              .read(ProgressPhotoProviders.controllerProvider)
              .asData
              ?.value
              .video !=
          null,
    );
    if (!mounted || source == null) return;
    await ref
        .read(ProgressPhotoProviders.controllerProvider.notifier)
        .pickVideo(source);
    await _revealFailure();
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final saved = await ref
        .read(ProgressPhotoProviders.controllerProvider.notifier)
        .save();
    if (!saved) await _revealFailure();
  }

  Future<void> _leave() async {
    final value = ref
        .read(ProgressPhotoProviders.controllerProvider)
        .asData
        ?.value;
    if (value?.busy ?? false) return;
    if (value != null && value.dirty && !value.saved) {
      final confirmed = await AppDialog.confirm(
        context,
        icon: OutlinedSvgAssets.exclamationTriangle,
        tone: AppDialogTone.ember,
        destructive: true,
        title: value.video == null && value.recoveredVideo == null
            ? AppStrings.progressPhotoDiscard
            : AppStrings.progressMediaDiscard,
        message: AppStrings.progressPhotoDiscardHint,
        confirmLabel: AppStrings.discardChanges,
        cancelLabel: DialogStrings.keepEditing,
      );
      if (!mounted || !confirmed) return;
      if (!await ref
          .read(ProgressPhotoProviders.controllerProvider.notifier)
          .discard()) {
        await _revealFailure();
        return;
      }
    }
    if (!mounted) return;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.home().name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(ProgressPhotoProviders.controllerProvider);
    final value = data.asData?.value;
    final busy = value?.busy ?? false;
    return PopScope(
      canPop:
          _allowPop ||
          (!busy && (!(value?.dirty ?? false) || (value?.saved ?? false))),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: context.colorScheme.surface,
        body: SafeArea(
          child: data.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.marginMobile,
                  ),
                  child: AppPageHeader(
                    title: ProgressCheckinStrings.newCheckin,
                    onBack: _leave,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(AppErrorStrings.progressMediaUnavailable),
                          TextButton(
                            onPressed: () {
                              ref.invalidate(
                                ProgressPhotoProviders.unitsProvider,
                              );
                              ref.invalidate(
                                ProgressPhotoProviders.controllerProvider,
                              );
                            },
                            child: const Text(AppStrings.retry),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            data: (state) => state.saved
                ? _ProgressPhotoSaved(onDone: _leave)
                : _form(state),
          ),
        ),
      ),
    );
  }

  Widget _form(ProgressPhotoState state) {
    final controller = ref.read(
      ProgressPhotoProviders.controllerProvider.notifier,
    );
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final added = ProgressPhotoLabels.poses.where(state.photos.containsKey);
    final heading = AppTextStyles.labelMd.copyWith(
      fontSize: AppFontSizes.lg,
      color: cs.onSurface,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.marginMobile,
          ),
          child: AppPageHeader(
            title: ProgressCheckinStrings.newCheckin,
            onBack: _leave,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('photo_form_scroll'),
            padding: const EdgeInsets.only(
              left: AppSpacing.marginMobile,
              right: AppSpacing.marginMobile,
              top: AppCaptureTokens.gap,
              bottom: AppSpacing.lg,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppProgressPhotoTokens.maxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.busy)
                      const LinearProgressIndicator(
                        semanticsLabel: AppStrings.progressPhotoWorking,
                      ),
                    if (state.failure != null)
                      Padding(
                        key: _errorRegion,
                        padding: const EdgeInsets.only(
                          bottom: AppCaptureTokens.gap,
                        ),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            state.failure!.message,
                            key: const ValueKey('photo_error'),
                            style: AppTextStyles.bodyMd.copyWith(
                              color: cs.error,
                            ),
                          ),
                        ),
                      ),
                    if (state.cancelled)
                      const Padding(
                        padding: EdgeInsets.only(bottom: AppCaptureTokens.gap),
                        child: Text(AppStrings.progressPhotoCancelled),
                      ),
                    if (state.recovered != null) ...[
                      ProgressPhotoPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              AppStrings.progressPhotoRecovered,
                              style: AppTextStyles.headlineMd,
                            ),
                            const Text(AppStrings.progressPhotoRecoveredHint),
                            Image.memory(
                              state.recovered!.preview,
                              height:
                                  AppProgressPhotoTokens.recoveryPreviewHeight,
                              fit: BoxFit.contain,
                            ),
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [
                                for (final pose in ProgressPhotoLabels.poses)
                                  TextButton(
                                    onPressed: state.busy
                                        ? null
                                        : () => _choose(pose, recovered: true),
                                    child: Text(ProgressPhotoLabels.pose(pose)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppCaptureTokens.gap),
                    ],
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        Text(AppStrings.progressPhotos, style: heading),
                        Text(
                          ProgressCheckinStrings.views(
                            added.length,
                            ProgressPhotoLabels.poses.length,
                          ),
                          style: AppTextStyles.bodySm.copyWith(
                            fontSize: AppFontSizes.sm,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppCaptureTokens.tileGap),
                    _grid(
                      columns: 2,
                      children: [
                        for (final pose in ProgressPhotoLabels.poses)
                          ProgressPoseTile(
                            pose: pose,
                            photo: state.photos[pose],
                            busy: state.busy,
                            onTap: () => _choose(pose),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppCaptureTokens.gap),
                    if (state.video == null && state.recoveredVideo == null)
                      ProgressAddVideoRow(
                        onTap: state.busy ? null : _chooseVideo,
                      )
                    else
                      ProgressVideoPanel(
                        state: state,
                        onChoose: _chooseVideo,
                        onRemove: () async {
                          await controller.removeVideo();
                          await _revealFailure();
                        },
                        onLimit: (seconds) {
                          controller.setVideoLimit(seconds);
                          _revealFailure();
                        },
                        onRecovered: _recoveredVideo,
                        onPreview: (id, ready) =>
                            controller.videoPreviewResult(id, ready: ready),
                      ),
                    const SizedBox(height: AppCaptureTokens.gap),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLowest,
                        border: Border.all(color: semantic.line),
                        borderRadius: BorderRadius.circular(
                          AppCaptureTokens.cardRadius,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            ProgressCheckinStrings.measurements,
                            style: heading.copyWith(
                              fontSize: AppFontSizes.body,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.controlGap),
                          _grid(
                            columns: _wide ? 2 : 1,
                            children: [
                              ProgressMeasureField(
                                key: const ValueKey('photo_bodyweight'),
                                label: AppStrings.progressPhotoWeight(
                                  state.units.weightUnit,
                                ),
                                controller: _weight,
                                enabled: !state.busy,
                                onChanged: (value) =>
                                    controller.updateFields(bodyweight: value),
                              ),
                              for (final measure
                                  in ProgressCheckinMeasure.values)
                                ProgressMeasureField(
                                  key: ValueKey(
                                    'checkin_measure_${measure.name}',
                                  ),
                                  label: ProgressCheckinStrings.measure(
                                    ProgressMeasureLabels.name(measure),
                                    state.units.heightUnit,
                                  ),
                                  controller: _lengths[measure]!,
                                  enabled: !state.busy,
                                  onChanged: (value) => controller
                                      .updateMeasurement(measure, value),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.controlGap),
                          AppTextField(
                            key: const ValueKey('photo_notes'),
                            controller: _notes,
                            enabled: !state.busy,
                            minLines: 2,
                            maxLines: 4,
                            labelText: AppStrings.notes,
                            hintText:
                                AppStrings.customExerciseInstructionsOptional,
                            textCapitalization: TextCapitalization.sentences,
                            onChanged: (value) =>
                                controller.updateFields(notes: value),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      key: const ValueKey('photo_save'),
                      style: AppPillButtons.primary(context).copyWith(
                        minimumSize: const WidgetStatePropertyAll(
                          Size.fromHeight(AppCaptureTokens.saveHeight),
                        ),
                      ),
                      onPressed: state.canSave ? _save : null,
                      child: Text(
                        state.busy
                            ? AppStrings.progressPhotoWorking
                            : ProgressCheckinStrings.save,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      ProgressCheckinStrings.savedLocally,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySm.copyWith(
                        fontSize: AppFontSizes.sm,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Two columns unless the screen is narrow or the text is large.
  bool get _wide =>
      MediaQuery.sizeOf(context).width >=
          AppProgressPhotoTokens.twoColumnsMinWidth &&
      MediaQuery.textScalerOf(context).scale(AppFontSizes.md) /
              AppFontSizes.md <
          AppProgressPhotoTokens.singleColumnTextScale;

  Widget _grid({required int columns, required List<Widget> children}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i += columns) ...[
            if (i > 0) const SizedBox(height: AppCaptureTokens.tileGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) const SizedBox(width: AppCaptureTokens.tileGap),
                  Expanded(
                    child: i + c < children.length
                        ? children[i + c]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ],
        ],
      );
}

class _ProgressPhotoSaved extends StatelessWidget {
  const _ProgressPhotoSaved({required this.onDone});
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ProgressPhotoIcon(OutlinedSvgAssets.checkCircle),
          const SizedBox(height: AppSpacing.lg),
          const Text(
            AppStrings.progressPhotoSaved,
            style: AppTextStyles.headlineMd,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            AppStrings.progressPhotoSavedHint,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          const ProgressReminderPanel(),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: onDone,
            style: AppButtonStyles.primary(
              context,
              minimumHeight: AppProgressPhotoTokens.controlSize,
            ),
            child: const Text(AppStrings.done),
          ),
        ],
      ),
    ),
  );
}
