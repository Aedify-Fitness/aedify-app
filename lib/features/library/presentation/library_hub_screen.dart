import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/presentation/exercise_library_screen.dart';
import 'package:aedify/features/exercise_library/presentation/library_strings.dart';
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
import 'package:intl/intl.dart';

/// Library tab: exercise search and browsing, with shortcuts to the body map
/// and saved workouts.
class LibraryHubScreen extends ConsumerStatefulWidget {
  const LibraryHubScreen({super.key});

  @override
  ConsumerState<LibraryHubScreen> createState() => _LibraryHubScreenState();
}

class _LibraryHubScreenState extends ConsumerState<LibraryHubScreen> {
  bool _creating = false;

  Future<void> _create() async {
    if (_creating) return;
    setState(() => _creating = true);
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await context.pushNamed<bool>(AppRoutes.customExerciseCreate().name);
      if (!mounted) return;
      await ref
          .read(AppProviders.exerciseSearchControllerProvider.notifier)
          .reload();
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = ref
        .watch(AppProviders.exerciseDatasetSyncControllerProvider)
        .asData
        ?.value
        .exerciseCount;
    final topInset =
        (AppSizing.homeContentTopOffset - MediaQuery.paddingOf(context).top)
            .clamp(0.0, AppSizing.homeContentTopOffset)
            .toDouble();
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: ExerciseLibraryScreen(
          embedded: true,
          header: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: _LibraryHeader(
              subtitle: count == null
                  ? LibraryStrings.worksOfflineSentence
                  : LibraryStrings.subtitle(
                      NumberFormat.decimalPattern().format(count),
                    ),
              creating: _creating,
              onCreate: _create,
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryHeader extends StatelessWidget {
  const _LibraryHeader({
    required this.subtitle,
    required this.creating,
    required this.onCreate,
  });

  final String subtitle;
  final bool creating;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  AppStrings.navLibrary,
                  style: AppTextStyles.pageTitle.copyWith(color: cs.onSurface),
                ),
              ),
              AppWhiteSpace.hXxs,
              Text(
                subtitle,
                style: AppTextStyles.bodySm.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        AppWhiteSpace.wControlGap,
        IconButton.filled(
          key: const ValueKey('library_hub_create_action'),
          tooltip: AppStrings.createExercise,
          onPressed: creating ? null : onCreate,
          style: IconButton.styleFrom(
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            fixedSize: const Size.square(AppSizing.minTouchTarget),
            shape: const CircleBorder(),
          ),
          icon: creating
              ? SizedBox.square(
                  dimension: AppSizing.iconSm,
                  child: CircularProgressIndicator(
                    color: cs.onPrimary,
                    strokeWidth: AppSizing.strokeWidth,
                    semanticsLabel: AppStrings.loading,
                  ),
                )
              : SvgPicture.asset(
                  OutlinedSvgAssets.plus,
                  width: AppSizing.iconSm,
                  height: AppSizing.iconSm,
                  colorFilter: ColorFilter.mode(cs.onPrimary, BlendMode.srcIn),
                ),
        ),
      ],
    );
  }
}
