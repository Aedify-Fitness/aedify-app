import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_details_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_equipment_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_experience_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_goals_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_limitations_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_max_lifts_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_schedule_step.dart';
import 'package:aedify/features/profile/application/profile_draft_bridge.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/features/profile/domain/profile_save_impact.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The parts of the profile that each open their own sheet.
enum ProfileSection {
  details(OnboardingStrings.detailsTitle, OnboardingStrings.detailsSubtitle),
  maxLifts(OnboardingStrings.maxLiftsTitle, OnboardingStrings.maxLiftsSubtitle),
  goals(AppStrings.goals, AppStrings.profileGoalsSubtitle),
  experience(
    OnboardingStrings.experience,
    OnboardingStrings.experienceSubtitle,
  ),
  schedule(OnboardingStrings.scheduleRow, OnboardingStrings.scheduleSubtitle),
  equipment(AppStrings.equipment, OnboardingStrings.equipmentSubtitle),
  body(AppStrings.profileBodyMetrics, null),
  limitations(
    AppStrings.injuriesAndLimitations,
    OnboardingStrings.limitsSubtitle,
  ),
  favourites(AppStrings.favoriteExercises, null),
  avoided(AppStrings.profileAvoidedExercises, null);

  const ProfileSection(this.title, this.subtitle);

  final String title;
  final String? subtitle;

  /// The onboarding step widget that edits this section.
  Widget editor(OnboardingDraft draft, ValueChanged<OnboardingDraft> update) {
    return switch (this) {
      details => OnboardingDetailsStep(
        draft: draft,
        onUpdateDraft: update,
        showBody: false,
      ),
      maxLifts => OnboardingMaxLiftsStep(draft: draft, onUpdateDraft: update),
      goals => OnboardingGoalsStep(draft: draft, onUpdateDraft: update),
      experience => OnboardingExperienceStep(
        draft: draft,
        onUpdateDraft: update,
      ),
      schedule => OnboardingScheduleStep(draft: draft, onUpdateDraft: update),
      equipment => OnboardingEquipmentStep(draft: draft, onUpdateDraft: update),
      body => OnboardingDetailsStep(
        draft: draft,
        onUpdateDraft: update,
        showIdentity: false,
      ),
      limitations => OnboardingLimitationsStep(
        draft: draft,
        onUpdateDraft: update,
        parts: const {OnboardingLimitsPart.areas, OnboardingLimitsPart.notes},
      ),
      favourites => OnboardingLimitationsStep(
        draft: draft,
        onUpdateDraft: update,
        parts: const {OnboardingLimitsPart.favourites},
      ),
      avoided => OnboardingLimitationsStep(
        draft: draft,
        onUpdateDraft: update,
        parts: const {OnboardingLimitsPart.avoid},
      ),
    };
  }

  /// [draft] as it is saved: bodyweight is always available, as in
  /// onboarding.
  OnboardingDraft prepare(OnboardingDraft draft) {
    if (this != equipment ||
        draft.equipmentAccess.contains(EquipmentTag.bodyweight)) {
      return draft;
    }
    return draft.copyWith(
      equipmentAccess: {...draft.equipmentAccess, EquipmentTag.bodyweight},
    );
  }
}

/// Bottom sheet that edits one [ProfileSection] and saves it on its own.
class ProfileSectionSheet extends ConsumerStatefulWidget {
  const ProfileSectionSheet({
    super.key,
    required this.section,
    required this.initial,
  });

  final ProfileSection section;

  /// The saved profile the sheet starts from.
  final ProfileEditDraft initial;

  static Future<void> show(
    BuildContext context, {
    required ProfileSection section,
    required ProfileEditDraft initial,
  }) => AppSheetPanel.show<void>(
    context,
    ProfileSectionSheet(section: section, initial: initial),
  );

  @override
  ConsumerState<ProfileSectionSheet> createState() =>
      _ProfileSectionSheetState();
}

class _ProfileSectionSheetState extends ConsumerState<ProfileSectionSheet> {
  late OnboardingDraft _draft = ProfileDraftBridge.toOnboarding(widget.initial);
  ProfileSaveImpact _impact = ProfileSaveImpact.none;
  String? _error;
  bool _saving = false;
  int _impactRequest = 0;

  ProfileEditDraft get _profileDraft => ProfileDraftBridge.toProfile(
    widget.section.prepare(_draft),
    widget.initial,
  );

  void _update(OnboardingDraft draft) {
    setState(() {
      _draft = draft;
      _error = null;
    });
    _checkImpact();
  }

  Future<void> _checkImpact() async {
    final request = ++_impactRequest;
    final impact = await ref
        .read(AppProviders.profileControllerProvider.notifier)
        .previewImpact(_profileDraft);
    // Ignore answers for edits the user has already changed again.
    if (!mounted || request != _impactRequest) return;
    setState(() => _impact = impact);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await ref
        .read(AppProviders.profileControllerProvider.notifier)
        .saveSection(_profileDraft);
    if (!mounted) return;
    if (error == null) {
      context.pop();
      return;
    }
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final muted = context.colorScheme.onSurfaceVariant;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppSheetPanel(
        key: ValueKey('profile-sheet-${section.name}'),
        title: section.title,
        subtitle: section.subtitle,
        children: [
          section.editor(_draft, _update),
          if (_impact != ProfileSaveImpact.none)
            Text(
              AppStrings.profileUpdateMayAffectPrograms,
              key: const ValueKey('profile-sheet-impact'),
              style: AppTextStyles.bodySm.copyWith(color: muted),
            ),
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                key: const ValueKey('profile-sheet-error'),
                style: AppTextStyles.bodySm.copyWith(
                  color: context.colorScheme.error,
                ),
              ),
            ),
          FilledButton(
            key: const ValueKey('profile-sheet-save'),
            style: AppPillButtons.primary(context),
            onPressed: _saving ? null : _save,
            child: Text(
              _saving
                  ? AppStrings.profileSaving
                  : AppStrings.profileSave(section.title),
            ),
          ),
        ],
      ),
    );
  }
}
