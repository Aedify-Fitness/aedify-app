import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'dart:async';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/features/exercise_library/application/exercise_view_choice_controller.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/exercise_library/custom_exercise_strings.dart';
import 'package:aedify/features/exercise_library/exercise_detail_strings.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/custom_exercise_demo_media_view.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_detail_instructions.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_detail_notes.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_detail_style.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_substitutions_sheet.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_video_section.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/svg_assets_solid.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Tabs on the exercise page. Performance opens the history page.
enum _DetailTab { guide, performance, notes }

/// An exercise's guide, muscles, instructions, private notes and local
/// preferences (ExerciseDetail design).
class ExerciseDetailScreen extends ConsumerStatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final int exerciseId;

  @override
  ConsumerState<ExerciseDetailScreen> createState() =>
      _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends ConsumerState<ExerciseDetailScreen> {
  _DetailTab _tab = _DetailTab.guide;

  @override
  void didUpdateWidget(covariant ExerciseDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseId != widget.exerciseId) _tab = _DetailTab.guide;
  }

  void _selectTab(_DetailTab tab) {
    if (tab == _DetailTab.performance) {
      context.pushNamed(
        AppRoutes.analyticsExerciseHistory().name,
        pathParameters: {'id': '${widget.exerciseId}'},
      );
      return;
    }
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final provider = AppProviders.exerciseDetailControllerProvider(
      widget.exerciseId,
    );
    final detailAsync = ref.watch(provider);
    final actions = ref.watch(
      AppProviders.exerciseDetailActionsControllerProvider(widget.exerciseId),
    );
    final controller = ref.read(
      AppProviders.exerciseDetailActionsControllerProvider(
        widget.exerciseId,
      ).notifier,
    );
    final detail = detailAsync.asData?.value;
    final isSaving = actions.isLoading || detailAsync.isLoading;

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppExerciseDetailTokens.maxScreenWidth,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.marginMobile,
                    right: AppSpacing.marginMobile,
                    top: AppSpacing.sm,
                  ),
                  child: AppPageHeader(
                    title: detail?.name ?? AppStrings.exerciseGuide,
                    trailing: detail == null
                        ? null
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (detail.isCustom) ...[
                                AppRoundButton(
                                  key: const Key('exercise_detail_edit'),
                                  asset: OutlinedSvgAssets.pencil,
                                  tooltip: CustomExerciseStrings.editTitle,
                                  onPressed: () async {
                                    await context.pushNamed(
                                      AppRoutes.customExerciseEdit().name,
                                      pathParameters: {'id': '${detail.id}'},
                                    );
                                    // Names and muscles may have changed, and
                                    // the exercise may have been deleted.
                                    ref.invalidate(provider);
                                    unawaited(
                                      ref
                                          .read(
                                            AppProviders
                                                .exerciseSearchControllerProvider
                                                .notifier,
                                          )
                                          .reload(),
                                    );
                                    final fresh = await ref.read(
                                      provider.future,
                                    );
                                    if (fresh == null && context.mounted) {
                                      AppPageHeader.goBack(context);
                                    }
                                  },
                                ),
                                AppWhiteSpace.wSm,
                              ],
                              _FavouriteButton(
                                isFavorite: detail.isFavorite,
                                onPressed: isSaving
                                    ? null
                                    : () => controller.setFavorite(
                                        !detail.isFavorite,
                                      ),
                              ),
                            ],
                          ),
                  ),
                ),
                Expanded(
                  child: detailAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: AppStrings.loading,
                      ),
                    ),
                    error: (_, _) => _DetailMessage(
                      icon: OutlinedSvgAssets.exclamationCircle,
                      title: AppStrings.exerciseDetailLoadFailed,
                      onRetry: () => ref.invalidate(provider),
                    ),
                    data: (detail) => detail == null
                        ? const _DetailMessage(
                            icon: OutlinedSvgAssets.informationCircle,
                            title: AppStrings.exerciseNotFound,
                          )
                        : _DetailContent(
                            key: ValueKey(detail.id),
                            detail: detail,
                            tab: _tab,
                            onTab: _selectTab,
                            isSaving: isSaving,
                            saveFailed: actions.hasError,
                            onAvoid: () =>
                                controller.setAvoided(!detail.isSubstitutedOut),
                            onSaveNotes: controller.saveNotes,
                          ),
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

class _FavouriteButton extends StatelessWidget {
  const _FavouriteButton({required this.isFavorite, required this.onPressed});

  final bool isFavorite;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: isFavorite,
      child: IconButton(
        tooltip: AppStrings.toggleFavorite,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: context.semanticColors.surface2,
          fixedSize: const Size.square(AppSizing.minTouchTarget),
          minimumSize: const Size.square(AppSizing.minTouchTarget),
        ),
        icon: SvgPicture.asset(
          isFavorite ? SolidSvgAssets.star : OutlinedSvgAssets.star,
          width: AppAccountTokens.headerIcon,
          height: AppAccountTokens.headerIcon,
          colorFilter: ColorFilter.mode(
            context.semanticColors.ember,
            BlendMode.srcIn,
          ),
        ),
      ),
    ),
  );
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({
    super.key,
    required this.detail,
    required this.tab,
    required this.onTab,
    required this.isSaving,
    required this.saveFailed,
    required this.onAvoid,
    required this.onSaveNotes,
  });

  final ExerciseDetailViewData detail;
  final _DetailTab tab;
  final ValueChanged<_DetailTab> onTab;
  final bool isSaving;
  final bool saveFailed;
  final VoidCallback onAvoid;
  final Future<void> Function(String) onSaveNotes;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppExerciseDetailTokens.sectionGap);
    return SingleChildScrollView(
      key: const Key('exercise_detail_scroll_view'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.marginMobile,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (detail.demoMedia case final media?)
            AspectRatio(
              key: const Key('exercise_detail_demo_media'),
              aspectRatio: AppCustomExerciseEditorTokens.demoAspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  AppCustomExerciseEditorTokens.demoRadius,
                ),
                child: ColoredBox(
                  color: context.semanticColors.surface2,
                  child: CustomExerciseDemoMediaView(
                    media: media,
                    placeholder: const SizedBox.expand(),
                  ),
                ),
              ),
            )
          else
            Consumer(
              builder: (context, ref, _) => ExerciseVideoSection(
                key: const Key('exercise_detail_video_section'),
                videos: detail.videos,
                choice: ref.watch(
                  ExerciseViewChoiceController.provider(detail.id),
                ),
                onChoice: ref
                    .read(
                      ExerciseViewChoiceController.provider(detail.id).notifier,
                    )
                    .choose,
                failureStates: ref.watch(
                  AppProviders.exerciseVideoStateControllerProvider,
                ),
                onRetry: () => ref
                    .read(
                      AppProviders
                          .exerciseVideoStateControllerProvider
                          .notifier,
                    )
                    .resetAll(),
              ),
            ),
          gap,
          _Tags(detail: detail),
          gap,
          AppSegmentedTabs(
            keyPrefix: 'exercise_detail_tab',
            labels: const [
              ExerciseDetailStrings.guide,
              AppStrings.performance,
              AppStrings.notes,
            ],
            selectedIndex: tab.index,
            onSelected: (index) => onTab(_DetailTab.values[index]),
          ),
          gap,
          if (tab == _DetailTab.notes)
            ExerciseDetailNotes(
              key: const Key('exercise_detail_notes_section'),
              initialNotes: detail.userNotes ?? '',
              isSaving: isSaving,
              onSave: onSaveNotes,
            )
          else ...[
            _MusclesWorked(detail: detail),
            gap,
            ExerciseDetailInstructions(
              key: const Key('exercise_detail_instructions_section'),
              detail: detail,
            ),
          ],
          gap,
          _Actions(
            detail: detail,
            isSaving: isSaving,
            saveFailed: saveFailed,
            onAvoid: onAvoid,
          ),
        ],
      ),
    );
  }
}

class _Tags extends StatelessWidget {
  const _Tags({required this.detail});

  final ExerciseDetailViewData detail;

  @override
  Widget build(BuildContext context) {
    final labels = [
      if (detail.equipment != null) detail.equipment!.dbValue,
      if (detail.mechanic != null) detail.mechanic!.dbValue,
      if (detail.force != null) detail.force!.dbValue,
      if (detail.difficulty != null) detail.difficulty!.dbValue,
      if (detail.isUnilateral) CustomExerciseStrings.oneSide,
      if (detail.mechanic == null && detail.force == null)
        detail.modality.dbValue,
    ].map(ExerciseDetailStyle.formatLabel).where((l) => l.trim().isNotEmpty);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final label in labels.toSet())
          _Tag(
            label: label,
            background: context.semanticColors.surface2,
            foreground: context.colorScheme.onSurface,
            weight: FontWeight.w500,
          ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.background,
    required this.foreground,
    this.weight = FontWeight.w600,
  });

  final String label;
  final Color background;
  final Color foreground;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(AppExerciseDetailTokens.tagRadius),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppExerciseDetailTokens.tagHorizontal,
        vertical: AppExerciseDetailTokens.tagVertical,
      ),
      child: Text(
        label,
        style: AppTextStyles.labelMd.copyWith(
          fontSize: AppFontSizes.label,
          fontWeight: weight,
          color: foreground,
        ),
      ),
    ),
  );
}

class _MusclesWorked extends StatelessWidget {
  const _MusclesWorked({required this.detail});

  final ExerciseDetailViewData detail;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final primary = detail.primaryMuscles.isNotEmpty
        ? detail.primaryMuscles
        : detail.muscleGroups.map((g) => g.label).toList();
    final secondary = detail.secondaryMuscles
        .where((m) => !primary.contains(m))
        .toList();
    return Container(
      key: const Key('exercise_detail_muscles'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: semantic.line),
        borderRadius: BorderRadius.circular(AppExerciseDetailTokens.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.musclesWorked,
            style: AppTextStyles.labelMd.copyWith(
              fontSize: AppFontSizes.body,
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: AppExerciseDetailTokens.innerGap),
          if (detail.muscleGroups.isNotEmpty) ...[
            _MuscleDiagram(detail: detail),
            const SizedBox(height: AppExerciseDetailTokens.innerGap),
          ],
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final muscle in primary)
                Semantics(
                  label: '${AppStrings.primary}: $muscle',
                  excludeSemantics: true,
                  child: _Tag(
                    label: muscle,
                    background: cs.primary,
                    foreground: cs.onPrimary,
                  ),
                ),
              for (final muscle in secondary)
                Semantics(
                  label: '${AppStrings.secondary}: $muscle',
                  excludeSemantics: true,
                  child: _Tag(
                    label: muscle,
                    background: semantic.irisSoft,
                    foreground: semantic.iris,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Front and back views with the exercise's muscles highlighted. The body
/// follows the video's male/female choice.
class _MuscleDiagram extends ConsumerWidget {
  const _MuscleDiagram({required this.detail});

  final ExerciseDetailViewData detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final body = ref
        .watch(ExerciseViewChoiceController.provider(detail.id))
        .body;
    final secondary = {
      for (final group in BodymapBucket.values)
        if (detail.secondaryMuscles.contains(group.label) &&
            !detail.primaryMuscles.contains(group.label))
          group,
    };
    final primary = detail.muscleGroups.difference(secondary);
    final names = [
      for (final group in {...primary, ...secondary}) group.label,
    ];
    return Row(
      key: const Key('exercise_detail_muscle_diagram'),
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final (side, label) in const [
          (BodymapViewSide.front, ExerciseDetailStrings.front),
          (BodymapViewSide.back, ExerciseDetailStrings.back),
        ])
          Flexible(
            child: BodymapFigure(
              side: side,
              body: body,
              primary: primary,
              secondary: secondary,
              height: AppExerciseDetailTokens.bodymapStageHeight,
              semanticLabel: ExerciseDetailStrings.diagram(label, names),
            ),
          ),
      ],
    );
  }
}

bool _largeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
    AppFontSizes.sm * AppExerciseDetailTokens.largeTextBreakpoint;

class _Actions extends ConsumerWidget {
  const _Actions({
    required this.detail,
    required this.isSaving,
    required this.saveFailed,
    required this.onAvoid,
  });

  final ExerciseDetailViewData detail;
  final bool isSaving;
  final bool saveFailed;
  final VoidCallback onAvoid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final label = AppTextStyles.labelMd.copyWith(
      inherit: false,
      fontSize: AppFontSizes.sm,
      fontWeight: FontWeight.w600,
    );
    const shape = StadiumBorder();
    const size = Size.fromHeight(AppExerciseDetailTokens.actionHeight);
    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.sm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (saveFailed) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              AppErrorStrings.exercisePreferenceSaveFailed,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySm.copyWith(color: cs.error),
            ),
          ),
          AppWhiteSpace.hSm,
        ],
        if (detail.isSubstitutedOut) ...[
          Text(
            AppStrings.exerciseAvoidedHint,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
          ),
          AppWhiteSpace.hSm,
        ],
        Builder(
          builder: (context) {
            final substitutions = FilledButton(
              key: const Key('exercise_detail_substitutions'),
              onPressed: () => AppSheetPanel.show<void>(
                context,
                ExerciseSubstitutionsSheet(detail: detail),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: semantic.surface2,
                foregroundColor: cs.onSurface,
                minimumSize: size,
                padding: padding,
                shape: shape,
                textStyle: label,
              ),
              child: const Text(
                AppStrings.substitutions,
                textAlign: TextAlign.center,
              ),
            );
            final avoid = MergeSemantics(
              child: Semantics(
                toggled: detail.isSubstitutedOut,
                child: OutlinedButton(
                  key: const Key('exercise_detail_substitute_action'),
                  onPressed: isSaving ? null : onAvoid,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: detail.isSubstitutedOut
                        ? cs.onSurface
                        : semantic.ember,
                    minimumSize: size,
                    padding: padding,
                    shape: shape,
                    side: BorderSide(color: semantic.line),
                    textStyle: label,
                  ),
                  child: isSaving
                      ? SizedBox.square(
                          dimension: AppSizing.iconSm,
                          child: CircularProgressIndicator(
                            strokeWidth: AppSizing.strokeWidth,
                            semanticsLabel: AppStrings.loading,
                          ),
                        )
                      : Text(
                          detail.isSubstitutedOut
                              ? AppStrings.allowExercise
                              : AppStrings.avoidExercise,
                          textAlign: TextAlign.center,
                        ),
                ),
              ),
            );
            if (_largeText(context)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  substitutions,
                  const SizedBox(height: AppExerciseDetailTokens.innerGap),
                  avoid,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: substitutions),
                const SizedBox(width: AppExerciseDetailTokens.innerGap),
                Expanded(child: avoid),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _DetailMessage extends StatelessWidget {
  const _DetailMessage({required this.icon, required this.title, this.onRetry});

  final String icon;
  final String title;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          SvgPicture.asset(
            icon,
            width: AppSizing.iconXxl,
            height: AppSizing.iconXxl,
            colorFilter: ColorFilter.mode(cs.onSurfaceVariant, BlendMode.srcIn),
          ),
          AppWhiteSpace.hMd,
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineSm.copyWith(
              fontSize: AppFontSizes.headline,
              color: cs.onSurface,
            ),
          ),
          if (onRetry != null) ...[
            AppWhiteSpace.hMd,
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(
                  AppExerciseDetailTokens.actionHeight,
                ),
                shape: const StadiumBorder(),
              ),
              child: const Text(AppStrings.tryAgain),
            ),
          ],
        ],
      ),
    );
  }
}
