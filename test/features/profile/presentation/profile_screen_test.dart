import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_format.dart';
import 'package:aedify/features/profile/data/profile_repository.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/features/profile/domain/profile_save_impact.dart';
import 'package:aedify/features/profile/domain/profile_view_data.dart';
import 'package:aedify/features/profile/presentation/profile_screen.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository([ProfileEditDraft? initial]) {
    if (initial != null) _profile = _toView(initial);
  }

  ProfileViewData? _profile;
  ProfileEditDraft? lastSaved;
  int saveCount = 0;
  bool failSave = false;
  ProfileSaveImpact impact = ProfileSaveImpact.none;

  @override
  Future<ProfileViewData?> getProfile() async => _profile;

  @override
  Future<void> saveProfile(ProfileEditDraft draft) async {
    if (failSave) throw StateError('save failed');
    saveCount++;
    lastSaved = draft;
    _profile = _toView(draft);
  }

  @override
  Future<ProfileSaveImpact> evaluateSaveImpact(ProfileEditDraft draft) async =>
      impact;

  static ProfileViewData _toView(ProfileEditDraft draft) => ProfileViewData(
    displayName: draft.displayName,
    sex: draft.sex,
    dateOfBirth: draft.dateOfBirth,
    bench1RmKg: draft.bench1RmKg,
    squat1RmKg: draft.squat1RmKg,
    deadlift1RmKg: draft.deadlift1RmKg,
    experienceLevel: draft.experienceLevel ?? ExperienceLevel.beginner,
    goals: draft.goals,
    equipmentAccess: draft.equipmentAccess,
    trainingDaysPerWeek: draft.trainingDaysPerWeek,
    trainingDays: draft.trainingDays,
    targetSessionLengthMinutes: draft.targetSessionLengthMinutes,
    preferredUnits: draft.preferredUnits,
    heightCm: draft.heightCm,
    bodyweightKg: draft.bodyweightKg,
    favoriteExerciseIds: draft.favoriteExerciseIds,
    substitutedExerciseIds: draft.substitutedExerciseIds,
    injuriesLimitations: draft.injuriesLimitations,
    otherNotes: draft.otherNotes,
  );
}

const _profile = ProfileEditDraft(
  displayName: 'Alex',
  experienceLevel: ExperienceLevel.intermediate,
  goals: {GoalTag.buildMuscle},
  equipmentAccess: {
    EquipmentTag.barbell,
    EquipmentTag.dumbbell,
    EquipmentTag.bodyweight,
  },
  trainingDaysPerWeek: 4,
  targetSessionLengthMinutes: 60,
  heightCm: 178,
  bodyweightKg: 81.9,
  favoriteExerciseIds: [1, 2, 3],
  substitutedExerciseIds: [4],
  injuriesLimitations: ['Knee'],
  bench1RmKg: 95,
  squat1RmKg: 125,
);

Widget _app(ProfileRepository repository) {
  final home = AppRoutes.home();
  final settings = AppRoutes.settings();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: home.path,
        name: home.name,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: settings.path,
        name: settings.name,
        builder: (context, state) => const Text('settings-page'),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      AppProviders.profileRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

Future<void> _pump(
  WidgetTester tester,
  ProfileRepository repository, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(_app(repository));
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  final save = find.byKey(const ValueKey('profile-sheet-save'));
  await tester.ensureVisible(save);
  await tester.tap(save);
  await tester.pumpAndSettle();
}

Finder _rowValue(String row, String value) => find.descendant(
  of: find.byKey(ValueKey('profile-row-$row')),
  matching: find.text(value),
);

void main() {
  testWidgets('shows loading state initially', (tester) async {
    await tester.pumpWidget(_app(_FakeProfileRepository(_profile)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('summarises the profile in the hero, tiles and rows', (
    tester,
  ) async {
    await _pump(tester, _FakeProfileRepository(_profile));

    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(
      find.text(
        '${OnboardingStrings.intermediateShort} · '
        '${AppStrings.profileDaysAWeek(4)}',
      ),
      findsOneWidget,
    );
    expect(find.text('95 kg'), findsOneWidget);
    expect(find.text('125 kg'), findsOneWidget);
    expect(find.text(OnboardingStrings.liftPlaceholder), findsOneWidget);

    expect(_rowValue('goals', 'Build muscle'), findsOneWidget);
    expect(
      _rowValue('experience', OnboardingStrings.intermediateShort),
      findsOneWidget,
    );
    expect(_rowValue('schedule', '4 days · 60 min'), findsOneWidget);
    expect(
      _rowValue('equipment', OnboardingStrings.selectedCount(2)),
      findsOneWidget,
    );
    expect(_rowValue('body', '178 cm · 81.9 kg'), findsOneWidget);
    expect(_rowValue('limitations', 'Knee'), findsOneWidget);
    expect(_rowValue('favourites', '3'), findsOneWidget);
    expect(_rowValue('avoided', '1'), findsOneWidget);
    expect(find.text(AppStrings.localOnlyNotice), findsOneWidget);
  });

  testWidgets('shows imperial values when the profile uses imperial', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeProfileRepository(
        _profile.copyWith(preferredUnits: PreferredUnit.imperial),
      ),
    );

    const unit = PreferredUnit.imperial;
    expect(find.text(OnboardingFormat.weight(95, unit)), findsOneWidget);
    expect(
      _rowValue(
        'body',
        '${OnboardingFormat.height(178, unit)} · '
            '${OnboardingFormat.weight(81.9, unit)}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the goals sheet saves only its section', (tester) async {
    final repository = _FakeProfileRepository(_profile);
    await _pump(tester, repository);

    await _open(tester, 'profile-row-goals');
    expect(find.byKey(const ValueKey('profile-sheet-goals')), findsOneWidget);
    expect(find.text(AppStrings.profileGoalsSubtitle), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding_goal_flexibility')));
    await tester.pumpAndSettle();
    await _save(tester);

    expect(find.byKey(const ValueKey('profile-sheet-goals')), findsNothing);
    expect(repository.lastSaved!.goals, {
      GoalTag.buildMuscle,
      GoalTag.flexibility,
    });
    expect(repository.lastSaved!.displayName, 'Alex');
    expect(repository.lastSaved!.bench1RmKg, 95);
    expect(_rowValue('goals', 'Build muscle, Flexibility'), findsOneWidget);
  });

  testWidgets('closing a sheet discards its edits', (tester) async {
    final repository = _FakeProfileRepository(_profile);
    await _pump(tester, repository);

    await _open(tester, 'profile-row-goals');
    await tester.tap(find.byKey(const ValueKey('onboarding_goal_flexibility')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('app_sheet_close')));
    await tester.pumpAndSettle();

    expect(repository.saveCount, 0);
    expect(_rowValue('goals', 'Build muscle'), findsOneWidget);
  });

  testWidgets('a blank name shows an error and blocks the save', (
    tester,
  ) async {
    final repository = _FakeProfileRepository(_profile);
    await _pump(tester, repository);

    await _open(tester, 'profile-edit-details');
    expect(find.byKey(const ValueKey('profile-sheet-details')), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('onboarding_display_name')),
        matching: find.byType(EditableText),
      ),
      '   ',
    );
    await tester.pumpAndSettle();
    await _save(tester);

    expect(repository.saveCount, 0);
    expect(find.byKey(const ValueKey('profile-sheet-error')), findsOneWidget);
    expect(find.text(AppStrings.displayNameRequired), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-sheet-details')), findsOneWidget);
  });

  testWidgets('a renamed profile updates the hero', (tester) async {
    final repository = _FakeProfileRepository(_profile);
    await _pump(tester, repository);

    await _open(tester, 'profile-edit-details');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('onboarding_display_name')),
        matching: find.byType(EditableText),
      ),
      'Sam',
    );
    await tester.pumpAndSettle();
    await _save(tester);

    expect(repository.lastSaved!.displayName, 'Sam');
    expect(find.byKey(const ValueKey('profile-name')), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('S'), findsOneWidget);
  });

  testWidgets('clearing a max lift saves it as unset', (tester) async {
    final repository = _FakeProfileRepository(_profile);
    await _pump(tester, repository);

    await _open(tester, 'profile-max-squat');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('onboarding_lift_squat')),
        matching: find.byType(EditableText),
      ),
      '',
    );
    await tester.pumpAndSettle();
    await _save(tester);

    expect(repository.lastSaved!.squat1RmKg, isNull);
    expect(repository.lastSaved!.bench1RmKg, 95);
    expect(find.text(OnboardingStrings.liftPlaceholder), findsNWidgets(2));
  });

  testWidgets('the equipment sheet always keeps bodyweight', (tester) async {
    final repository = _FakeProfileRepository(
      _profile.copyWith(equipmentAccess: {EquipmentTag.barbell}),
    );
    await _pump(tester, repository);

    await _open(tester, 'profile-row-equipment');
    await _save(tester);

    expect(
      repository.lastSaved!.equipmentAccess,
      containsAll([EquipmentTag.barbell, EquipmentTag.bodyweight]),
    );
  });

  testWidgets('warns when an edit may affect active programmes', (
    tester,
  ) async {
    final repository = _FakeProfileRepository(_profile);
    await _pump(tester, repository);

    await _open(tester, 'profile-row-experience');
    expect(find.byKey(const ValueKey('profile-sheet-impact')), findsNothing);

    repository.impact = ProfileSaveImpact.mayAffectActiveProgrammes;
    await tester.tap(
      find.byKey(const ValueKey('onboarding_experience_advanced')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-sheet-impact')), findsOneWidget);
    expect(
      find.text(AppStrings.profileUpdateMayAffectPrograms),
      findsOneWidget,
    );
  });

  testWidgets('a failed save keeps the sheet open with a message', (
    tester,
  ) async {
    final repository = _FakeProfileRepository(_profile)..failSave = true;
    await _pump(tester, repository);

    await _open(tester, 'profile-row-schedule');
    await _save(tester);

    expect(
      find.byKey(const ValueKey('profile-sheet-schedule')),
      findsOneWidget,
    );
    expect(find.text(AppErrorStrings.profileSaveFailedMessage), findsOneWidget);
  });

  testWidgets('the settings button opens Settings', (tester) async {
    await _pump(tester, _FakeProfileRepository(_profile));

    await _open(tester, 'profile-settings');

    expect(find.text('settings-page'), findsOneWidget);
  });

  testWidgets('unset values read as not set or none', (tester) async {
    await _pump(
      tester,
      _FakeProfileRepository(
        const ProfileEditDraft(
          displayName: 'Alex',
          experienceLevel: ExperienceLevel.beginner,
        ),
      ),
    );

    expect(find.text(OnboardingStrings.liftPlaceholder), findsNWidgets(3));
    expect(_rowValue('goals', OnboardingStrings.none), findsOneWidget);
    expect(_rowValue('schedule', OnboardingStrings.notSet), findsOneWidget);
    expect(_rowValue('body', OnboardingStrings.notSet), findsOneWidget);
    expect(_rowValue('limitations', OnboardingStrings.none), findsOneWidget);
    expect(_rowValue('favourites', OnboardingStrings.none), findsOneWidget);
  });

  testWidgets('stacks the hero and tiles with large text', (tester) async {
    await _pump(tester, _FakeProfileRepository(_profile), textScale: 1.6);

    final bench = tester.getTopLeft(
      find.byKey(const ValueKey('profile-max-bench')),
    );
    final squat = tester.getTopLeft(
      find.byKey(const ValueKey('profile-max-squat')),
    );
    expect(squat.dx, bench.dx);
    expect(squat.dy, greaterThan(bench.dy));
    expect(tester.takeException(), isNull);
  });
}
