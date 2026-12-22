import 'package:aedify/features/exercise_library/application/similar_exercises_provider.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/exercise_library/exercise_detail_strings.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/exercise_detail_style.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Lists local exercises that train the same main muscle group.
class ExerciseSubstitutionsSheet extends ConsumerWidget {
  const ExerciseSubstitutionsSheet({super.key, required this.detail});

  final ExerciseDetailViewData detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muscle = detail.mainMuscleGroup?.label;
    final similar = ref.watch(SimilarExercises.provider(detail.id));
    final cs = context.colorScheme;
    return AppSheetPanel(
      title: AppStrings.substitutions,
      subtitle: muscle == null
          ? ExerciseDetailStrings.substitutionsHint
          : ExerciseDetailStrings.substitutionsFor(muscle.toLowerCase()),
      children: [
        similar.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: CircularProgressIndicator(
                semanticsLabel: AppStrings.loading,
              ),
            ),
          ),
          error: (_, _) => Text(
            AppStrings.exerciseDetailLoadFailed,
            style: AppTextStyles.bodyMd.copyWith(color: cs.error),
          ),
          data: (items) => items.isEmpty
              ? Text(
                  ExerciseDetailStrings.noSubstitutions,
                  style: AppTextStyles.bodyMd.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                )
              : Column(
                  key: const Key('exercise_substitutions_list'),
                  children: [
                    for (final item in items)
                      _SubstituteRow(
                        item: item,
                        sameEquipment:
                            detail.equipment != null &&
                            item.equipment == detail.equipment,
                        onTap: () {
                          context.pop();
                          context.pushNamed(
                            AppRoutes.exerciseDetail().name,
                            pathParameters: {'id': '${item.id}'},
                          );
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _SubstituteRow extends StatelessWidget {
  const _SubstituteRow({
    required this.item,
    required this.sameEquipment,
    required this.onTap,
  });

  final ExerciseListItem item;
  final bool sameEquipment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final meta = [
      if (item.equipment != null)
        ExerciseDetailStyle.formatLabel(item.equipment!.dbValue),
      if (sameEquipment) ExerciseDetailStrings.sameEquipment,
    ].join(' · ');
    return InkWell(
      key: ValueKey('exercise_substitute_${item.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Container(
              width: AppExerciseDetailTokens.substituteThumb,
              height: AppExerciseDetailTokens.substituteThumb,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: semantic.surface2,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              child: SvgPicture.asset(
                OutlinedSvgAssets.arrowsRightLeft,
                width: AppSizing.iconSm,
                height: AppSizing.iconSm,
                colorFilter: ColorFilter.mode(
                  cs.onSurfaceVariant,
                  BlendMode.srcIn,
                ),
              ),
            ),
            AppWhiteSpace.wControlGap,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: AppTextStyles.labelMd.copyWith(
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  if (meta.isNotEmpty)
                    Text(
                      meta,
                      style: AppTextStyles.bodySm.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            SvgPicture.asset(
              OutlinedSvgAssets.chevronRight,
              width: AppSizing.iconSm,
              height: AppSizing.iconSm,
              colorFilter: ColorFilter.mode(
                cs.onSurfaceVariant,
                BlendMode.srcIn,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
