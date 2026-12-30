import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// No-results state (design `SearchEmpty`): what was searched, which filters
/// may be hiding results, and ways out — create the exercise or clear the
/// filters.
class ExerciseSearchEmptyState extends StatelessWidget {
  const ExerciseSearchEmptyState({
    super.key,
    required this.query,
    required this.activeFilters,
    this.onCreate,
    this.onClearFilters,
    this.emptyMessage,
  });

  /// The search text; empty when only filters are set.
  final String query;

  /// Labels of the filters that are on.
  final List<String> activeFilters;

  /// Creates a custom exercise named after [query].
  final VoidCallback? onCreate;
  final VoidCallback? onClearFilters;

  /// Replaces the hint, for lists such as Recent that can be empty without
  /// a search.
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final searched = query.trim().isNotEmpty;
    final hint =
        emptyMessage ??
        (activeFilters.isEmpty
            ? ExerciseFilterStrings.tryShorterNoFilters
            : ExerciseFilterStrings.checkFilters(activeFilters));
    return Padding(
      key: const ValueKey('exercise_search_empty'),
      padding: const EdgeInsets.only(
        top: AppLibraryTokens.emptyTop,
        left: AppSpacing.controlGap,
        right: AppSpacing.controlGap,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ExcludeSemantics(
              child: Container(
                width: AppLibraryTokens.emptyIconTile,
                height: AppLibraryTokens.emptyIconTile,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.semanticColors.surface2,
                  borderRadius: BorderRadius.circular(
                    AppLibraryTokens.emptyIconRadius,
                  ),
                ),
                child: SvgPicture.asset(
                  OutlinedSvgAssets.magnifyingGlass,
                  width: AppLibraryTokens.emptyIconSize,
                  height: AppLibraryTokens.emptyIconSize,
                  colorFilter: ColorFilter.mode(
                    cs.onSurfaceVariant,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
          AppWhiteSpace.hControlGap,
          Semantics(
            liveRegion: true,
            header: true,
            child: Text(
              searched
                  ? ExerciseFilterStrings.noMatches(query.trim())
                  : AppStrings.noExercisesFound,
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineMd.copyWith(color: cs.onSurface),
            ),
          ),
          AppWhiteSpace.hControlGap,
          Text(
            hint,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(color: cs.onSurfaceVariant),
          ),
          if ((searched && onCreate != null) || onClearFilters != null)
            AppWhiteSpace.hMd,
          if (searched && onCreate != null) ...[
            FilledButton(
              key: const ValueKey('exercise_search_create'),
              style: AppPillButtons.primary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size.fromHeight(AppLibraryTokens.emptyPrimaryHeight),
                ),
              ),
              onPressed: onCreate,
              child: Text(
                ExerciseFilterStrings.create(
                  ExerciseFilterStrings.nameFromQuery(query),
                ),
                textAlign: TextAlign.center,
              ),
            ),
            AppWhiteSpace.hSm,
          ],
          if (onClearFilters != null)
            FilledButton(
              key: const ValueKey('exercise_search_clear_filters'),
              style: AppPillButtons.secondary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size.fromHeight(AppLibraryTokens.emptySecondaryHeight),
                ),
              ),
              onPressed: onClearFilters,
              child: const Text(
                AppStrings.clearFilters,
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
