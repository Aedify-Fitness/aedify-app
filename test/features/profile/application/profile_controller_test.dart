import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/daos/user_profile_dao.dart';
import 'package:aedify/features/profile/data/drift_profile_repository.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import '../../../support/privacy/privacy_sentinel_values.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/strength_anchor_dao.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() {
    db.close();
  });

  ProviderContainer createContainer() {
    return ProviderContainer(
      overrides: [
        AppProviders.appDatabaseProvider.overrideWithValue(db),
        AppProviders.userProfileDaoProvider.overrideWithValue(
          UserProfileDao(db),
        ),
        AppProviders.strengthAnchorDaoProvider.overrideWithValue(
          StrengthAnchorDao(db),
        ),
        AppProviders.profileRepositoryProvider.overrideWithValue(
          DriftProfileRepository(
            database: db,
            userProfileDao: UserProfileDao(db),
            strengthAnchorDao: StrengthAnchorDao(db),
          ),
        ),
      ],
    );
  }

  group('ProfileController', () {
    test('initial build loads existing profile or empty state', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();

      final state = container.read(AppProviders.profileControllerProvider);
      expect(state.hasError, isFalse);
      expect(state.requireValue.isLoading, isFalse);
    });

    test('updateDraft updates state', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();
      await controller.updateDraft(
        const ProfileEditDraft(
          experienceLevel: ExperienceLevel.advanced,
          goals: {GoalTag.buildMuscle, GoalTag.increaseStrength},
        ),
      );

      final state = container.read(AppProviders.profileControllerProvider);
      expect(
        state.requireValue.draft!.experienceLevel,
        equals(ExperienceLevel.advanced),
      );
      expect(state.requireValue.draft!.goals, contains(GoalTag.buildMuscle));
    });

    test('save persists profile', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();

      await controller.updateDraft(
        const ProfileEditDraft(
          displayName: '  Sam  ',
          experienceLevel: ExperienceLevel.intermediate,
          preferredUnits: PreferredUnit.imperial,
        ),
      );

      await controller.save();

      final state = container.read(AppProviders.profileControllerProvider);
      expect(state.requireValue.isSaving, isFalse);
      expect(state.requireValue.hasError, isFalse);
      expect(state.requireValue.profile, isNotNull);
      expect(state.requireValue.profile!.displayName, 'Sam');
    });

    test('save is blocked when the display name is blank', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();
      for (final name in [null, '', '   ']) {
        await controller.updateDraft(
          ProfileEditDraft(
            displayName: name,
            experienceLevel: ExperienceLevel.intermediate,
          ),
        );
        await controller.save();

        final state = container.read(AppProviders.profileControllerProvider);
        expect(
          state.requireValue.validationMessage,
          equals(AppStrings.displayNameRequired),
        );
        expect(state.requireValue.profile, isNull);
      }
    });

    test(
      'save surfaces validation error when experienceLevel missing',
      () async {
        final container = createContainer();
        final controller = container.read(
          AppProviders.profileControllerProvider.notifier,
        );

        await controller.build();
        await controller.updateDraft(
          const ProfileEditDraft(displayName: 'Sam'),
        );

        await controller.save();

        final state = container.read(AppProviders.profileControllerProvider);
        expect(
          state.requireValue.validationMessage,
          equals(AppStrings.onboardingValidationRequired),
        );
      },
    );

    test('reload refreshes state', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();
      await controller.updateDraft(
        const ProfileEditDraft(
          displayName: 'Sam',
          experienceLevel: ExperienceLevel.beginner,
        ),
      );
      await controller.save();

      await controller.reload();

      final state = container.read(AppProviders.profileControllerProvider);
      expect(state.requireValue.isLoading, isFalse);
      expect(state.requireValue.profile, isNotNull);
    });

    test('updatePreferredUnits updates draft units', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();

      await controller.updatePreferredUnits(PreferredUnit.imperial);

      final state = container.read(AppProviders.profileControllerProvider);
      expect(state.requireValue.draft!.preferredUnits, PreferredUnit.imperial);
    });

    test('updateBodyweightFromDisplay converts to canonical kg', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();
      await controller.updateDraft(
        const ProfileEditDraft(
          experienceLevel: ExperienceLevel.beginner,
          preferredUnits: PreferredUnit.imperial,
        ),
      );

      await controller.updateBodyweightFromDisplay('154');

      final state = container.read(AppProviders.profileControllerProvider);
      expect(state.requireValue.draft!.bodyweightKg, closeTo(69.9, 0.1));
    });

    test('save failure exposes safe message without leaking notes', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();
      await controller.updateDraft(
        ProfileEditDraft(
          displayName: 'Sam',
          experienceLevel: ExperienceLevel.intermediate,
          otherNotes: PrivacySentinelValues.fakeProfileNote,
        ),
      );

      db.close();

      await controller.save();

      final state = container.read(AppProviders.profileControllerProvider);
      expect(state.requireValue.isSaving, isFalse);
      expect(state.requireValue.hasError, isTrue);
      expect(state.requireValue.errorCode, equals('profile_save_failed'));
      expect(
        state.requireValue.errorMessage,
        equals(AppErrorStrings.profileSaveFailedMessage),
      );
      expect(
        state.requireValue.errorMessage,
        isNot(contains(PrivacySentinelValues.fakeProfileNote)),
      );
    });

    test(
      'impact evaluation does not expose profile notes in error state',
      () async {
        final container = createContainer();
        final controller = container.read(
          AppProviders.profileControllerProvider.notifier,
        );

        await controller.build();
        await controller.updateDraft(
          ProfileEditDraft(
            experienceLevel: ExperienceLevel.beginner,
            otherNotes: PrivacySentinelValues.fakeProfileNote,
          ),
        );

        final state = container.read(AppProviders.profileControllerProvider);
        expect(state.requireValue.impact, isNotNull);
        expect(state.requireValue.hasError, isFalse);
        expect(
          state.requireValue.draft!.otherNotes,
          equals(PrivacySentinelValues.fakeProfileNote),
        );
      },
    );

    test('updateHeightFromDisplay converts to canonical cm', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );

      await controller.build();
      await controller.updateDraft(
        const ProfileEditDraft(
          experienceLevel: ExperienceLevel.beginner,
          preferredUnits: PreferredUnit.imperial,
        ),
      );

      await controller.updateHeightFromDisplay('69');

      final state = container.read(AppProviders.profileControllerProvider);
      expect(state.requireValue.draft!.heightCm, closeTo(175.3, 0.1));
    });
    test('saveSection saves a trimmed draft and updates the state', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );
      await container.read(AppProviders.profileControllerProvider.future);

      final error = await controller.saveSection(
        const ProfileEditDraft(
          displayName: '  Sam  ',
          experienceLevel: ExperienceLevel.intermediate,
          goals: {GoalTag.buildMuscle},
        ),
      );

      expect(error, isNull);
      final state = container.read(AppProviders.profileControllerProvider);
      expect(state.requireValue.profile!.displayName, 'Sam');
      expect(state.requireValue.draft!.displayName, 'Sam');
      expect(state.requireValue.draft!.goals, {GoalTag.buildMuscle});
    });

    test('saveSection returns the message and keeps the state', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );
      await container.read(AppProviders.profileControllerProvider.future);
      final before = container
          .read(AppProviders.profileControllerProvider)
          .requireValue;

      final error = await controller.saveSection(
        const ProfileEditDraft(
          displayName: '   ',
          experienceLevel: ExperienceLevel.intermediate,
        ),
      );

      expect(error, AppStrings.displayNameRequired);
      final after = container
          .read(AppProviders.profileControllerProvider)
          .requireValue;
      expect(after.profile, before.profile);
      expect(after.draft, before.draft);
    });

    test('previewImpact leaves the state untouched', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.profileControllerProvider.notifier,
      );
      await container.read(AppProviders.profileControllerProvider.future);
      final before = container
          .read(AppProviders.profileControllerProvider)
          .requireValue;

      await controller.previewImpact(
        const ProfileEditDraft(
          displayName: 'Sam',
          experienceLevel: ExperienceLevel.advanced,
        ),
      );

      expect(
        container.read(AppProviders.profileControllerProvider).requireValue,
        same(before),
      );
    });
  });
}
