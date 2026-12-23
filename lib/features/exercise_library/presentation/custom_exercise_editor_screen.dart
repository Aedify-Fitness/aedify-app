import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/exercise_library/application/custom_exercise_editor_controller.dart';
import 'package:aedify/features/exercise_library/application/custom_exercise_editor_phase.dart';
import 'package:aedify/features/exercise_library/application/custom_exercise_editor_state.dart';
import 'package:aedify/features/exercise_library/custom_exercise_strings.dart';
import 'package:aedify/features/exercise_library/data/custom_exercise_media_picker.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_editor_mode.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_validation_error.dart';
import 'package:aedify/features/exercise_library/presentation/library_strings.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/custom_exercise_editor_sections.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/custom_exercise_editor_style.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/custom_exercise_error_banner.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/custom_exercise_muscles_sheet.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/delete_custom_exercise_dialog.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/discard_custom_exercise_changes_dialog.dart';
import 'package:aedify/shared/components/app_list_tile.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Defines a local exercise while keeping editing and persistence separate.
class CustomExerciseEditorScreen extends ConsumerStatefulWidget {
  const CustomExerciseEditorScreen.create({super.key, this.initialName})
    : mode = CustomExerciseEditorMode.create,
      exerciseId = null;

  const CustomExerciseEditorScreen.edit({super.key, required this.exerciseId})
    : mode = CustomExerciseEditorMode.edit,
      initialName = null;

  final CustomExerciseEditorMode mode;
  final int? exerciseId;

  /// Name to start a new exercise with, such as a search with no results.
  final String? initialName;

  @override
  ConsumerState<CustomExerciseEditorScreen> createState() =>
      _CustomExerciseEditorScreenState();
}

class _CustomExerciseEditorScreenState
    extends ConsumerState<CustomExerciseEditorScreen> {
  final _scrollController = ScrollController();
  bool _confirming = false;
  bool _leaving = false;

  CustomExerciseEditorArgs get _args =>
      (mode: widget.mode, exerciseId: widget.exerciseId);

  CustomExerciseEditorController get _controller => ref.read(
    AppProviders.customExerciseEditorControllerProvider(_args).notifier,
  );

  void _close({bool? result}) {
    if (_leaving || !mounted) return;
    _leaving = true;
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = AppProviders.customExerciseEditorControllerProvider(_args);
    if (context.canPop()) {
      context.pop(result);
    } else {
      context.goNamed(AppRoutes.exercises().name);
    }
    ref.invalidate(provider);
  }

  Future<void> _requestClose() async {
    if (_confirming || _leaving) return;
    final state = ref
        .read(AppProviders.customExerciseEditorControllerProvider(_args))
        .asData
        ?.value;
    if (state?.isSaving ?? false) return;
    if (state?.isDirty != true) {
      _close(
        result: state?.phase == CustomExerciseEditorPhase.saved ? true : null,
      );
      return;
    }
    _confirming = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final discard = await showDialog<bool>(
        context: context,
        builder: (_) => DiscardCustomExerciseChangesDialog(
          onDiscard: _controller.discardChanges,
        ),
      );
      if (discard == true && mounted) _close();
    } finally {
      _confirming = false;
    }
  }

  Future<void> _confirmDelete() async {
    if (_confirming || _leaving) return;
    final state = ref
        .read(AppProviders.customExerciseEditorControllerProvider(_args))
        .asData
        ?.value;
    if (state == null || state.isSaving) return;
    _confirming = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await showDialog<void>(
        context: context,
        builder: (_) =>
            DeleteCustomExerciseDialog(onConfirm: () => _controller.delete()),
      );
    } finally {
      _confirming = false;
    }
  }

  void _save() {
    FocusManager.instance.primaryFocus?.unfocus();
    _controller.save();
  }

  Future<void> _editMuscles(CustomExerciseEditorState state) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await CustomExerciseMusclesSheet.show(
      context,
      primary: state.draft.muscleGroups,
      secondary: state.draft.secondaryMuscleGroups,
    );
    if (result == null || !mounted) return;
    _controller.setMuscles(
      primary: result.primary,
      secondary: result.secondary,
    );
  }

  Future<void> _editDemo(CustomExerciseEditorState state) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await AppSheetPanel.show<_DemoChoice>(
      context,
      _DemoSheet(hasMedia: state.draft.demoMedia != null),
    );
    if (choice == null || !mounted) return;
    if (choice == _DemoChoice.remove) {
      _controller.removeDemoMedia();
      return;
    }
    final failure = await _controller.pickDemoMedia(
      type: choice.type!,
      source: choice.source!,
    );
    if (failure == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (failure) {
          DemoMediaPickFailure.denied => CustomExerciseStrings.demoDenied,
          DemoMediaPickFailure.tooLarge => CustomExerciseStrings.demoTooLarge,
          DemoMediaPickFailure.unavailable =>
            CustomExerciseStrings.demoUnavailable,
        }),
      ),
    );
  }

  void _revealErrors() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final duration = CustomExerciseEditorStyle.motionDuration(context);
      if (duration == Duration.zero) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.animateTo(
          0,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = AppProviders.customExerciseEditorControllerProvider(_args);
    ref.listen(provider, (previous, next) {
      final state = next.asData?.value;
      if (state == null) return;
      if (previous?.asData == null && widget.initialName != null) {
        _controller.seedName(widget.initialName!);
      }
      if (state.phase == CustomExerciseEditorPhase.deleted) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _close(result: true),
        );
      } else if ((state.hasValidationErrors &&
              !identical(
                previous?.asData?.value.validationErrors,
                state.validationErrors,
              )) ||
          (state.phase == CustomExerciseEditorPhase.failure &&
              previous?.asData?.value.phase !=
                  CustomExerciseEditorPhase.failure)) {
        _revealErrors();
      }
    });
    final asyncState = ref.watch(provider);
    final state = asyncState.asData?.value;
    final busy = state?.isSaving ?? false;
    final saved = state?.phase == CustomExerciseEditorPhase.saved;
    final deleted = state?.phase == CustomExerciseEditorPhase.deleted;
    final showForm = state != null && !saved && !deleted && !state.isLoading;
    final usesMetricUnits =
        ref.watch(AnalyticsViewProviders.unitsProvider).asData?.value !=
        PreferredUnit.imperial;

    return PopScope(
      canPop: !busy && (state?.isDirty != true),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          if (!_leaving) {
            _leaving = true;
            ref.invalidate(provider);
          }
        } else {
          _requestClose();
        }
      },
      child: Scaffold(
        key: const Key('custom_exercise_editor_screen'),
        backgroundColor: context.colorScheme.surface,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppCustomExerciseEditorTokens.maxContentWidth,
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppCustomExerciseEditorTokens.pageHorizontal,
                      right: AppCustomExerciseEditorTokens.pageHorizontal,
                      top: AppCustomExerciseEditorTokens.pageTop,
                      bottom: AppSpacing.sm,
                    ),
                    child: AppPageHeader(
                      title: widget.mode == CustomExerciseEditorMode.create
                          ? CustomExerciseStrings.newTitle
                          : CustomExerciseStrings.editTitle,
                      onBack: busy ? () {} : _requestClose,
                      trailing: showForm
                          ? _SaveButton(busy: busy, onSave: _save)
                          : null,
                    ),
                  ),
                  Expanded(
                    child: asyncState.when(
                      loading: () => const _EditorLoading(),
                      error: (_, _) => _EditorMessage(
                        message: AppStrings.customExerciseLoadFailed,
                        onAction: () => ref.invalidate(provider),
                        actionLabel: AppStrings.retry,
                      ),
                      data: (state) {
                        if (state.isLoading || deleted) {
                          return const _EditorLoading();
                        }
                        if (saved) {
                          return _EditorMessage(
                            message: AppStrings.customExerciseSaved,
                            icon: OutlinedSvgAssets.checkBadge,
                            onAction: () => _close(result: true),
                            actionLabel: AppStrings.done,
                          );
                        }
                        return _EditorForm(
                          state: state,
                          busy: busy,
                          usesMetricUnits: usesMetricUnits,
                          scrollController: _scrollController,
                          controller: _controller,
                          onEditMuscles: () => _editMuscles(state),
                          onEditDemo: () => _editDemo(state),
                          onDelete: widget.mode == CustomExerciseEditorMode.edit
                              ? _confirmDelete
                              : null,
                        );
                      },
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

class _EditorForm extends StatelessWidget {
  const _EditorForm({
    required this.state,
    required this.busy,
    required this.usesMetricUnits,
    required this.scrollController,
    required this.controller,
    required this.onEditMuscles,
    required this.onEditDemo,
    required this.onDelete,
  });

  final CustomExerciseEditorState state;
  final bool busy;
  final bool usesMetricUnits;
  final ScrollController scrollController;
  final CustomExerciseEditorController controller;
  final VoidCallback onEditMuscles;
  final VoidCallback onEditDemo;
  final VoidCallback? onDelete;

  String? _error(CustomExerciseValidationScope scope) => state.validationErrors
      .where((error) => error.scope == scope)
      .map((error) => error.message)
      .firstOrNull;

  static String _capitalised(String value) =>
      value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

  String _previewMeta() {
    final draft = state.draft;
    final equipment = CustomExerciseEquipmentTiles.options
        .where((option) => option.$1 == draft.equipment)
        .map((option) => option.$2)
        .firstOrNull;
    final mechanic = draft.mechanic;
    final primary = draft.muscleGroups.isEmpty
        ? null
        : draft.muscleGroups.first.label;
    return _capitalised(
      LibraryStrings.meta([
        ?equipment,
        if (mechanic != null)
          CustomExerciseStrings.mechanic(mechanic).toLowerCase(),
        ?primary?.toLowerCase(),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = state.draft;
    const gap = SizedBox(height: AppCustomExerciseEditorTokens.sectionGap);
    const inner = SizedBox(height: AppCustomExerciseEditorTokens.innerGap);
    return SingleChildScrollView(
      key: const Key('custom_exercise_editor_scroll'),
      controller: scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        left: AppCustomExerciseEditorTokens.pageHorizontal,
        right: AppCustomExerciseEditorTokens.pageHorizontal,
        top: AppSpacing.sm,
        bottom:
            AppCustomExerciseEditorTokens.pageBottom +
            MediaQuery.paddingOf(context).bottom +
            MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: AbsorbPointer(
        absorbing: busy,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.phase == CustomExerciseEditorPhase.failure &&
                state.errorMessage != null) ...[
              CustomExerciseErrorBanner(
                message: state.errorMessage!,
                onRetry: () => state.errorCode == 'delete_failed'
                    ? controller.delete()
                    : controller.save(),
              ),
              gap,
            ],
            if (state.hasValidationErrors) ...[
              const CustomExerciseErrorBanner(
                message: AppStrings.customExerciseMissingFields,
              ),
              gap,
            ],
            CustomExerciseDemoSlot(media: draft.demoMedia, onTap: onEditDemo),
            gap,
            CustomExerciseNameAndType(
              initialName: draft.name,
              onNameChanged: controller.rename,
              modality: draft.modality,
              onModalityChanged: controller.setModality,
              errorText: _error(CustomExerciseValidationScope.name),
            ),
            gap,
            CustomExerciseSectionHeader(
              title: CustomExerciseStrings.musclesWorked,
              actionLabel: CustomExerciseStrings.editOnBodyMap,
              actionKey: const ValueKey('custom_exercise_edit_muscles'),
              onAction: onEditMuscles,
            ),
            inner,
            CustomExerciseMusclesCard(
              primary: draft.muscleGroups,
              secondary: draft.secondaryMuscleGroups,
              onEdit: onEditMuscles,
              errorText: _error(CustomExerciseValidationScope.muscleGroups),
            ),
            gap,
            const CustomExerciseSectionHeader(
              title: CustomExerciseStrings.equipment,
              trailingText: CustomExerciseStrings.pickOne,
            ),
            inner,
            CustomExerciseEquipmentTiles(
              selected: draft.equipment,
              onSelected: controller.setEquipment,
            ),
            gap,
            const CustomExerciseSectionHeader(
              title: CustomExerciseStrings.howYouLogIt,
            ),
            inner,
            CustomExerciseLoggingSection(
              loggingType: draft.loggingType,
              onLoggingTypeChanged: controller.setLoggingType,
              mechanic: draft.mechanic,
              onMechanicChanged: controller.setMechanic,
              isUnilateral: draft.isUnilateral,
              onUnilateralChanged: controller.setUnilateral,
              usesMetricUnits: usesMetricUnits,
            ),
            gap,
            const CustomExerciseSectionHeader(
              title: CustomExerciseStrings.instructions,
              trailingText: CustomExerciseStrings.optional,
            ),
            inner,
            CustomExerciseStepCards(
              steps: draft.steps,
              onAdd: controller.addStep,
              onChanged: (index, value) =>
                  controller.updateStep(index: index, value: value),
              onRemove: controller.removeStep,
              errorIndexes: {
                for (final error in state.validationErrors) ?error.stepIndex,
              },
            ),
            gap,
            const CustomExerciseSectionHeader(
              title: CustomExerciseStrings.previewInLibrary,
            ),
            inner,
            CustomExerciseLibraryPreview(
              name: draft.name.trim().isEmpty
                  ? CustomExerciseStrings.previewNamePlaceholder
                  : draft.name.trim(),
              meta: _previewMeta(),
              media: draft.demoMedia,
            ),
            if (onDelete != null) ...[
              gap,
              TextButton(
                key: const Key('custom_exercise_delete_action'),
                onPressed: busy ? null : onDelete,
                style: TextButton.styleFrom(
                  foregroundColor: context.colorScheme.error,
                  minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
                  textStyle: AppTextStyles.labelMd,
                ),
                child: const Text(CustomExerciseStrings.deleteExercise),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.busy, required this.onSave});

  final bool busy;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return FilledButton(
      key: const Key('custom_exercise_primary_action'),
      onPressed: busy ? null : onSave,
      style: FilledButton.styleFrom(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        minimumSize: const Size(
          AppSizing.minTouchTarget,
          AppCustomExerciseEditorTokens.saveButtonHeight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.labelMd.copyWith(
          fontSize: AppFontSizes.body,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: busy
          ? SizedBox.square(
              dimension: AppSizing.iconSm,
              child: CircularProgressIndicator(
                strokeWidth: AppSizing.strokeWidth,
                color: cs.onSurfaceVariant,
                semanticsLabel: AppStrings.loading,
              ),
            )
          : const Text(AppStrings.save),
    );
  }
}

enum _DemoChoice {
  takePhoto(DemoMediaType.photo, DemoMediaSource.camera),
  choosePhoto(DemoMediaType.photo, DemoMediaSource.gallery),
  recordVideo(DemoMediaType.video, DemoMediaSource.camera),
  chooseVideo(DemoMediaType.video, DemoMediaSource.gallery),
  remove(null, null);

  const _DemoChoice(this.type, this.source);

  final DemoMediaType? type;
  final DemoMediaSource? source;
}

class _DemoSheet extends StatelessWidget {
  const _DemoSheet({required this.hasMedia});

  final bool hasMedia;

  @override
  Widget build(BuildContext context) {
    Widget option(_DemoChoice choice, String title, String asset) =>
        AppListTile(
          key: ValueKey('custom_exercise_demo_${choice.name}'),
          title: title,
          leadingAsset: asset,
          onTap: () => context.pop(choice),
        );
    return AppSheetPanel(
      title: CustomExerciseStrings.demoSheetTitle,
      subtitle: CustomExerciseStrings.demoSheetSubtitle,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            option(
              _DemoChoice.takePhoto,
              CustomExerciseStrings.takePhoto,
              OutlinedSvgAssets.camera,
            ),
            option(
              _DemoChoice.choosePhoto,
              CustomExerciseStrings.choosePhoto,
              OutlinedSvgAssets.photo,
            ),
            option(
              _DemoChoice.recordVideo,
              CustomExerciseStrings.recordVideo,
              OutlinedSvgAssets.videoCamera,
            ),
            option(
              _DemoChoice.chooseVideo,
              CustomExerciseStrings.chooseVideo,
              OutlinedSvgAssets.playCircle,
            ),
            if (hasMedia)
              option(
                _DemoChoice.remove,
                CustomExerciseStrings.removeDemo,
                OutlinedSvgAssets.trash,
              ),
          ],
        ),
      ],
    );
  }
}

class _EditorLoading extends StatelessWidget {
  const _EditorLoading();
  @override
  Widget build(BuildContext context) => const Center(
    child: CircularProgressIndicator(semanticsLabel: AppStrings.loading),
  );
}

class _EditorMessage extends StatelessWidget {
  const _EditorMessage({
    required this.message,
    required this.onAction,
    required this.actionLabel,
    this.icon = OutlinedSvgAssets.exclamationCircle,
  });
  final String message;
  final String icon;
  final VoidCallback onAction;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - AppSpacing.xxl).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SvgPicture.asset(
                icon,
                width: AppSizing.iconXxl,
                height: AppSizing.iconXxl,
                colorFilter: ColorFilter.mode(
                  CustomExerciseEditorStyle.accent(context),
                  BlendMode.srcIn,
                ),
              ),
              AppWhiteSpace.hMd,
              Text(
                message,
                textAlign: TextAlign.center,
                style: CustomExerciseEditorStyle.heading(context),
              ),
              AppWhiteSpace.hLg,
              FilledButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
        ),
      ),
    );
  }
}
