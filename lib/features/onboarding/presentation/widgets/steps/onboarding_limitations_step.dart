import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/features/workout_builder/domain/exercise_reference.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The sections of [OnboardingLimitationsStep]; Profile shows them in
/// separate sheets.
enum OnboardingLimitsPart { areas, avoid, favourites, notes }

/// Step 6 · Limitations: areas to protect, exercises to avoid, favourite
/// exercises and free-text notes. All optional.
class OnboardingLimitationsStep extends StatelessWidget {
  const OnboardingLimitationsStep({
    super.key,
    required this.draft,
    required this.onUpdateDraft,
    this.parts = const {...OnboardingLimitsPart.values},
  });

  /// Which sections to show, in their usual order.
  final Set<OnboardingLimitsPart> parts;

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;

  /// Area labels, stored verbatim in `limitations` for AI context.
  static const areas = [
    AppStrings.onboardingLimitationNone,
    AppStrings.onboardingLimitationNeck,
    AppStrings.onboardingLimitationShoulder,
    AppStrings.onboardingLimitationElbow,
    AppStrings.onboardingLimitationWrist,
    AppStrings.onboardingLimitationLowerBack,
    AppStrings.onboardingLimitationHip,
    AppStrings.onboardingLimitationKnee,
    AppStrings.onboardingLimitationAnkle,
  ];

  @override
  Widget build(BuildContext context) {
    final columns = OnboardingLayout.largeText(context) ? 2 : 4;
    final sections = <Widget>[
      if (parts.contains(OnboardingLimitsPart.areas))
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OnboardingLabel(
              OnboardingStrings.areasToProtect,
              size: AppFontSizes.body,
            ),
            AppWhiteSpace.hCompact,
            for (var start = 0; start < areas.length; start += columns) ...[
              if (start > 0) AppWhiteSpace.hSm,
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = start; i < start + columns; i++) ...[
                      if (i > start) AppWhiteSpace.wSm,
                      Expanded(
                        child: i < areas.length
                            ? OnboardingToggleTile(
                                key: ValueKey<String>('onboarding_area_$i'),
                                label: areas[i],
                                selected: draft.limitations.contains(areas[i]),
                                style: OnboardingToggleStyle.ember,
                                height: AppOnboardingTokens.areaHeight,
                                radius: AppOnboardingTokens.areaRadius,
                                textStyle: AppTextStyles.bodySm.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                                onTap: () => _toggleArea(areas[i]),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      if (parts.contains(OnboardingLimitsPart.avoid))
        _ExerciseChips(
          key: const ValueKey<String>('onboarding_avoid_exercises'),
          title: OnboardingStrings.exercisesToAvoid,
          ids: draft.substitutedExerciseIds,
          warning: true,
          onRemove: (id) => onUpdateDraft(
            draft.copyWith(
              substitutedExerciseIds: [
                for (final e in draft.substitutedExerciseIds)
                  if (e != id) e,
              ],
            ),
          ),
          onAdd: (context, ref) => OnboardingExercisePicker.show(
            context: context,
            ref: ref,
            currentIds: draft.substitutedExerciseIds,
            excludedIds: draft.favoriteExerciseIds,
            onDone: (ids) =>
                onUpdateDraft(draft.copyWith(substitutedExerciseIds: ids)),
          ),
        ),
      if (parts.contains(OnboardingLimitsPart.favourites))
        _ExerciseChips(
          key: const ValueKey<String>('onboarding_favorite_exercises'),
          title: AppStrings.favoriteExercises,
          ids: draft.favoriteExerciseIds,
          warning: false,
          onRemove: (id) => onUpdateDraft(
            draft.copyWith(
              favoriteExerciseIds: [
                for (final e in draft.favoriteExerciseIds)
                  if (e != id) e,
              ],
            ),
          ),
          onAdd: (context, ref) => OnboardingExercisePicker.show(
            context: context,
            ref: ref,
            currentIds: draft.favoriteExerciseIds,
            excludedIds: draft.substitutedExerciseIds,
            onDone: (ids) =>
                onUpdateDraft(draft.copyWith(favoriteExerciseIds: ids)),
          ),
        ),
      if (parts.contains(OnboardingLimitsPart.notes))
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OnboardingLabel(
              OnboardingStrings.otherNotes,
              size: AppFontSizes.body,
            ),
            const SizedBox(height: AppOnboardingTokens.labelGap),
            OnboardingTextInput(
              key: const ValueKey<String>('onboarding_notes'),
              value: draft.notes ?? '',
              hint: OnboardingStrings.otherNotesHint,
              semanticLabel: OnboardingStrings.otherNotes,
              maxLines: AppOnboardingTokens.notesLines,
              maxLength: AppOnboardingTokens.notesMaxLength,
              textCapitalization: TextCapitalization.sentences,
              style: AppTextStyles.bodyMd.copyWith(
                color: context.colorScheme.onSurface,
              ),
              onChanged: (text) => onUpdateDraft(
                text.trim().isEmpty
                    ? draft.copyWith(clearNotes: true)
                    : draft.copyWith(notes: text),
              ),
            ),
          ],
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, section) in sections.indexed) ...[
          if (i > 0) const SizedBox(height: AppOnboardingTokens.sectionGap),
          section,
        ],
      ],
    );
  }

  /// "None" is exclusive: picking it clears the areas, and picking an area
  /// clears "None".
  void _toggleArea(String area) {
    const none = AppStrings.onboardingLimitationNone;
    final current = draft.limitations;
    final List<String> updated;
    if (current.contains(area)) {
      updated = [
        for (final item in current)
          if (item != area) item,
      ];
    } else if (area == none) {
      updated = [
        for (final item in current)
          if (!areas.contains(item)) item,
        none,
      ];
    } else {
      updated = [
        for (final item in current)
          if (item != none) item,
        area,
      ];
    }
    onUpdateDraft(draft.copyWith(limitations: updated));
  }
}

/// Opens the shared exercise picker for favourites or exercises to avoid.
class OnboardingExercisePicker {
  OnboardingExercisePicker._();

  static Future<void> show({
    required BuildContext context,
    required WidgetRef ref,
    required List<int> currentIds,
    required Iterable<int> excludedIds,
    required ValueChanged<List<int>> onDone,
  }) async {
    final items = await ref
        .read(AppProviders.exerciseRepositoryProvider)
        .searchExercises(const ExerciseFilterState());
    if (!context.mounted) return;

    final currentIdSet = currentIds.toSet();
    final initialSelections = [
      for (final item in items)
        if (currentIdSet.contains(item.id))
          ExerciseReference(
            exerciseId: item.id,
            name: item.name,
            modality: item.modality.dbValue,
            loggingType: item.loggingType.dbValue,
            equipment: item.equipment?.dbValue,
            isCustom: item.isCustom,
          ),
    ];

    final search = ref.read(
      AppProviders.exerciseSearchControllerProvider.notifier,
    );
    await search.clearFilters();
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddExerciseBottomSheet(
        initialSelections: initialSelections,
        excludedExerciseIds: excludedIds,
        onSelectExercises: (exercises) =>
            onDone([for (final exercise in exercises) exercise.exerciseId]),
      ),
    );

    await search.clearFilters();
  }
}

class _ExerciseChips extends ConsumerWidget {
  const _ExerciseChips({
    super.key,
    required this.title,
    required this.ids,
    required this.warning,
    required this.onRemove,
    required this.onAdd,
  });

  final String title;
  final List<int> ids;
  final bool warning;
  final ValueChanged<int> onRemove;
  final void Function(BuildContext context, WidgetRef ref) onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ids.take(AppOnboardingTokens.visibleExerciseChips);
    final overflow = ids.length - visible.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnboardingLabel(title, size: AppFontSizes.body),
        AppWhiteSpace.hCompact,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final id in visible)
              _ExerciseChip(
                label: ref
                    .watch(AppProviders.exerciseDetailControllerProvider(id))
                    .when(
                      data: (detail) =>
                          detail?.name ?? AppStrings.exerciseNotFound,
                      loading: () => OnboardingStrings.exerciseLoading,
                      error: (_, _) => AppStrings.exerciseNotFound,
                    ),
                warning: warning,
                onRemove: () => onRemove(id),
              ),
            if (overflow > 0)
              _ExerciseChip(
                label: OnboardingStrings.moreExercises(overflow),
                warning: warning,
              ),
            _AddChip(
              key: ValueKey<String>(
                warning ? 'onboarding_add_avoid' : 'onboarding_add_favorite',
              ),
              onTap: () => onAdd(context, ref),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExerciseChip extends StatelessWidget {
  const _ExerciseChip({
    required this.label,
    required this.warning,
    this.onRemove,
  });

  final String label;
  final bool warning;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final bg = warning ? colors.emberSoft : colors.surface2;
    final fg = warning ? colors.ember : context.colorScheme.onSurface;
    return Container(
      constraints: const BoxConstraints(
        minHeight: AppOnboardingTokens.chipHeight,
      ),
      padding: EdgeInsets.only(
        left: AppSpacing.roomy,
        right: onRemove == null ? AppSpacing.roomy : AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.labelMd.copyWith(
                fontSize: AppFontSizes.sm,
                color: fg,
              ),
            ),
          ),
          if (onRemove != null)
            IconButton(
              tooltip: OnboardingStrings.removeExercise(label),
              onPressed: onRemove,
              visualDensity: VisualDensity.compact,
              icon: SvgPicture.asset(
                OutlinedSvgAssets.closeBold,
                width: AppOnboardingTokens.chipIcon,
                height: AppOnboardingTokens.chipIcon,
                colorFilter: ColorFilter.mode(fg, BlendMode.srcIn),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  const _AddChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: DashedBorderPainter(
        color: context.semanticColors.line,
        strokeWidth: AppSizing.divider,
        dashWidth: AppSpacing.xs,
        gapWidth: AppSpacing.xs,
        borderRadius: AppOnboardingTokens.chipHeight / 2,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppOnboardingTokens.chipHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.roomy,
                vertical: AppSpacing.snug,
              ),
              child: Text(
                OnboardingStrings.addExercise,
                style: AppTextStyles.labelMd.copyWith(
                  fontSize: AppFontSizes.sm,
                  color: context.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
