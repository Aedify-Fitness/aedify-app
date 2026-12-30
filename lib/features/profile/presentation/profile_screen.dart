import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_format.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_equipment_step.dart';
import 'package:aedify/features/profile/application/profile_controller.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/features/profile/presentation/widgets/profile_section_sheet.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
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

/// Profile v2: a summary page where each row opens its own edit sheet.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(AppProviders.profileControllerProvider);
    void reload() =>
        ref.read(AppProviders.profileControllerProvider.notifier).reload();

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: profileAsync.when(
          loading: () =>
              const _Shell(child: Center(child: CircularProgressIndicator())),
          error: (_, _) => _Shell(
            child: _ErrorView(
              message: AppErrorStrings.profileLoadFailedMessage,
              onRetry: reload,
            ),
          ),
          data: (state) {
            if (state.isLoading) {
              return const _Shell(
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (state.hasError) {
              return _Shell(
                child: _ErrorView(
                  message:
                      state.errorMessage ??
                      AppErrorStrings.profileLoadFailedMessage,
                  onRetry: reload,
                ),
              );
            }
            return _ProfileContent(state: state);
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => AppPageHeader(
    title: AppStrings.profile,
    trailing: AppRoundButton(
      key: const ValueKey('profile-settings'),
      asset: OutlinedSvgAssets.cog6Tooth,
      tooltip: AppStrings.settings,
      onPressed: () => context.pushNamed(AppRoutes.settings().name),
    ),
  );
}

/// Header above a non-scrolling body (loading and error states).
class _Shell extends StatelessWidget {
  const _Shell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppAccountTokens.pagePadding,
      vertical: AppAccountTokens.pageTop,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Header(),
        Expanded(child: child),
      ],
    ),
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              OutlinedSvgAssets.exclamationCircle,
              width: AppSpacing.xxl,
              height: AppSpacing.xxl,
              colorFilter: ColorFilter.mode(
                context.colorScheme.error,
                BlendMode.srcIn,
              ),
            ),
            AppWhiteSpace.hMd,
            Text(
              message,
              style: AppTextStyles.bodyMd.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            AppWhiteSpace.hLg,
            FilledButton(
              onPressed: onRetry,
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({required this.state});

  final ProfileState state;

  @override
  Widget build(BuildContext context) {
    final draft = state.draft ?? const ProfileEditDraft();
    final unit = draft.preferredUnits;
    void open(ProfileSection section) =>
        ProfileSectionSheet.show(context, section: section, initial: draft);

    AppGroupRow row(ProfileSection section, String value) => AppGroupRow(
      key: ValueKey('profile-row-${section.name}'),
      label: section.title,
      value: value,
      onTap: () => open(section),
    );

    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppAccountTokens.pagePadding,
        vertical: AppAccountTokens.pageTop,
      ),
      children: [
        const _Header(),
        AppWhiteSpace.hMd,
        _HeroCard(draft: draft, onEdit: () => open(ProfileSection.details)),
        AppWhiteSpace.hMd,
        _MaxTiles(draft: draft, onTap: () => open(ProfileSection.maxLifts)),
        AppWhiteSpace.hMd,
        AppGroupCard(
          title: AppStrings.profileTraining,
          children: [
            row(ProfileSection.goals, _ProfileSummary.goals(draft)),
            row(ProfileSection.experience, _ProfileSummary.experience(draft)),
            row(ProfileSection.schedule, _ProfileSummary.schedule(draft)),
            row(
              ProfileSection.equipment,
              OnboardingStrings.selectedCount(
                OnboardingEquipment.selectedGear(draft.equipmentAccess).length,
              ),
            ),
          ],
        ),
        AppWhiteSpace.hMd,
        AppGroupCard(
          title: AppStrings.profileBodyAndLimits,
          children: [
            row(ProfileSection.body, _ProfileSummary.body(draft, unit)),
            row(ProfileSection.limitations, _ProfileSummary.limits(draft)),
            row(
              ProfileSection.favourites,
              _ProfileSummary.count(draft.favoriteExerciseIds.length),
            ),
            row(
              ProfileSection.avoided,
              _ProfileSummary.count(draft.substitutedExerciseIds.length),
            ),
          ],
        ),
        AppWhiteSpace.hMd,
        Text(
          AppStrings.localOnlyNotice,
          textAlign: TextAlign.center,
          style: AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w400,
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        AppWhiteSpace.hLg,
      ],
    );
  }
}

/// Row values for the profile summary.
class _ProfileSummary {
  _ProfileSummary._();

  static String goals(ProfileEditDraft draft) => draft.goals.isEmpty
      ? OnboardingStrings.none
      : draft.goals
            .map(OnboardingFormat.goal)
            .join(AppStrings.profileListSeparator);

  static String experience(ProfileEditDraft draft) {
    final level = draft.experienceLevel;
    return level == null
        ? OnboardingStrings.notSet
        : OnboardingFormat.experience(level);
  }

  static String schedule(ProfileEditDraft draft) {
    final days = draft.trainingDaysPerWeek;
    if (days == null) return OnboardingStrings.notSet;
    return AppStrings.profileScheduleSummary(
      days,
      draft.targetSessionLengthMinutes,
    );
  }

  static String body(ProfileEditDraft draft, PreferredUnit unit) {
    final parts = [
      if (draft.heightCm != null)
        OnboardingFormat.height(draft.heightCm!, unit),
      if (draft.bodyweightKg != null)
        OnboardingFormat.weight(draft.bodyweightKg!, unit),
    ];
    return parts.isEmpty
        ? OnboardingStrings.notSet
        : parts.join(AppStrings.profileDotSeparator);
  }

  static String limits(ProfileEditDraft draft) {
    if (draft.injuriesLimitations.isNotEmpty) {
      return draft.injuriesLimitations.join(AppStrings.profileListSeparator);
    }
    final hasNotes = draft.otherNotes?.trim().isNotEmpty ?? false;
    return hasNotes ? AppStrings.profileNotesAdded : OnboardingStrings.none;
  }

  static String count(int count) =>
      count == 0 ? OnboardingStrings.none : '$count';

  static String subtitle(ProfileEditDraft draft) {
    final level = draft.experienceLevel;
    final days = draft.trainingDaysPerWeek;
    return [
      if (level != null) OnboardingFormat.experience(level),
      if (days != null) AppStrings.profileDaysAWeek(days),
    ].join(AppStrings.profileDotSeparator);
  }
}

/// Ink card with the avatar initial, name, level and an Edit button.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.draft, required this.onEdit});

  final ProfileEditDraft draft;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final name = draft.displayName?.trim() ?? '';
    final subtitle = _ProfileSummary.subtitle(draft);
    final largeText =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.body) >
        AppFontSizes.body * AppAccountTokens.largeTextScale;

    final avatar = Container(
      width: AppAccountTokens.heroAvatar,
      height: AppAccountTokens.heroAvatar,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
      child: ExcludeSemantics(
        child: Text(
          name.isEmpty ? '' : name.characters.first.toUpperCase(),
          style: AppTextStyles.headlineMd.copyWith(
            fontFamily: AppTextStyles.interTight,
            fontSize: AppFontSizes.xxl,
            fontWeight: FontWeight.w700,
            color: scheme.onPrimary,
          ),
        ),
      ),
    );
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name.isEmpty ? AppStrings.profileNamePlaceholder : name,
          key: const ValueKey('profile-name'),
          style: AppTextStyles.titleMd.copyWith(
            fontSize: AppFontSizes.xl,
            color: scheme.surface,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          AppWhiteSpace.hXxs,
          Text(
            subtitle,
            style: AppTextStyles.bodySm.copyWith(
              color: scheme.surface.withValues(
                alpha: AppAccountTokens.heroSubtitleOpacity,
              ),
            ),
          ),
        ],
      ],
    );
    final edit = OutlinedButton(
      key: const ValueKey('profile-edit-details'),
      onPressed: onEdit,
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.surface,
        side: BorderSide(color: scheme.surface),
        shape: const StadiumBorder(),
        minimumSize: const Size(
          AppSizing.minTouchTarget,
          AppAccountTokens.heroEditHeight,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppAccountTokens.heroEditHorizontal,
        ),
        textStyle: AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.sm),
      ),
      child: const Text(AppStrings.edit),
    );

    return Container(
      padding: const EdgeInsets.all(AppAccountTokens.heroCardPadding),
      decoration: BoxDecoration(
        color: scheme.onSurface,
        borderRadius: BorderRadius.circular(AppAccountTokens.heroCardRadius),
      ),
      child: largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                avatar,
                const SizedBox(height: AppAccountTokens.heroCardGap),
                labels,
                const SizedBox(height: AppAccountTokens.heroCardGap),
                edit,
              ],
            )
          : Row(
              children: [
                avatar,
                const SizedBox(width: AppAccountTokens.heroCardGap),
                Expanded(child: labels),
                const SizedBox(width: AppAccountTokens.heroCardGap),
                edit,
              ],
            ),
    );
  }
}

/// Three tiles for the known 1RMs; tapping any opens the max lifts sheet.
class _MaxTiles extends StatelessWidget {
  const _MaxTiles({required this.draft, required this.onTap});

  final ProfileEditDraft draft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unit = draft.preferredUnits;
    final tiles = [
      _MaxTile(
        key: const ValueKey('profile-max-bench'),
        label: AppStrings.profileBench1Rm,
        kg: draft.bench1RmKg,
        unit: unit,
        onTap: onTap,
      ),
      _MaxTile(
        key: const ValueKey('profile-max-squat'),
        label: AppStrings.squat1Rm,
        kg: draft.squat1RmKg,
        unit: unit,
        onTap: onTap,
      ),
      _MaxTile(
        key: const ValueKey('profile-max-deadlift'),
        label: AppStrings.deadlift1Rm,
        kg: draft.deadlift1RmKg,
        unit: unit,
        onTap: onTap,
      ),
    ];
    final largeText =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.body) >
        AppFontSizes.body * AppAccountTokens.largeTextScale;
    if (largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, tile) in tiles.indexed) ...[
            if (i > 0) const SizedBox(height: AppAccountTokens.maxTileGap),
            tile,
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, tile) in tiles.indexed) ...[
            if (i > 0) const SizedBox(width: AppAccountTokens.maxTileGap),
            Expanded(child: tile),
          ],
        ],
      ),
    );
  }
}

class _MaxTile extends StatelessWidget {
  const _MaxTile({
    super.key,
    required this.label,
    required this.kg,
    required this.unit,
    required this.onTap,
  });

  final String label;
  final double? kg;
  final PreferredUnit unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final radius = BorderRadius.circular(AppAccountTokens.maxTileRadius);
    final value = kg == null
        ? OnboardingStrings.liftPlaceholder
        : OnboardingFormat.weight(kg!, unit);
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: context.semanticColors.line),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Semantics(
          button: true,
          label: '$label, ${kg == null ? OnboardingStrings.notSet : value}',
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.all(AppAccountTokens.maxTilePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelXs.copyWith(
                    fontWeight: FontWeight.w400,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                AppWhiteSpace.hXxs,
                Text(
                  value,
                  style: AppTextStyles.titleMd.copyWith(
                    fontFamily: AppTextStyles.interTight,
                    fontSize: AppFontSizes.xl,
                    color: scheme.onSurface,
                  ),
                ),
                if (kg == null) ...[
                  AppWhiteSpace.hXxs,
                  Text(
                    OnboardingStrings.notSet,
                    style: AppTextStyles.labelXs.copyWith(
                      fontSize: AppFontSizes.tag,
                      fontWeight: FontWeight.w400,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
