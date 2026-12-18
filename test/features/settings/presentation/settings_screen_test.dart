import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/application/exercise_dataset_sync_controller.dart';
import 'package:aedify/features/exercise_library/application/exercise_dataset_sync_state.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/settings/application/settings_summary_providers.dart';
import 'package:aedify/features/settings/data/settings_repository.dart';
import 'package:aedify/features/settings/domain/settings_edit_draft.dart';
import 'package:aedify/features/settings/domain/settings_view_data.dart';
import 'package:aedify/features/settings/presentation/settings_screen.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/theme_mode_setting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedSyncNotifier extends ExerciseDatasetSyncController {
  _FixedSyncNotifier(this._state);

  final ExerciseDatasetSyncState _state;

  @override
  Future<ExerciseDatasetSyncState> build() async => _state;
}

class _FakeSettingsRepository implements SettingsRepository {
  _FakeSettingsRepository({this.progressMediaEnabled = true});

  final bool progressMediaEnabled;
  final saved = <SettingsEditDraft>[];

  @override
  Future<SettingsViewData> getSettings() async {
    final last = saved.isEmpty ? const SettingsEditDraft() : saved.last;
    return SettingsViewData(
      preferredUnits: last.preferredUnits,
      themeMode: last.themeMode,
      notificationsEnabled: last.notificationsEnabled,
      workoutTimerSoundEnabled: last.workoutTimerSoundEnabled,
      exerciseAudioEnabled: last.exerciseAudioEnabled,
      crashlyticsEnabled: last.crashlyticsEnabled,
      redactionStrictMode: last.redactionStrictMode,
      diagnosticsEnabled: false,
      aiEnabled: true,
      importsEnabled: true,
      sharingEnabled: true,
      progressMediaEnabled: progressMediaEnabled,
      physiqueAnalysisEnabled: true,
    );
  }

  @override
  Future<void> saveSettings(SettingsEditDraft draft) async {
    saved.add(draft);
  }
}

class _FailingSettingsRepository implements SettingsRepository {
  @override
  Future<SettingsViewData> getSettings() async {
    throw Exception('connection failed');
  }

  @override
  Future<void> saveSettings(SettingsEditDraft draft) async {}
}

Widget _wrap(
  ExerciseDatasetSyncState syncState, {
  _FakeSettingsRepository? repository,
  String? keyLabel,
  double textScale = 1,
}) {
  final repo = repository ?? _FakeSettingsRepository();
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: ProviderScope(
        overrides: [
          AppProviders.exerciseDatasetSyncControllerProvider.overrideWith(
            () => _FixedSyncNotifier(syncState),
          ),
          AppProviders.settingsRepositoryProvider.overrideWith((ref) => repo),
          SettingsSummaryProviders.activeKeyLabelProvider.overrideWith(
            (ref) async => keyLabel,
          ),
          SettingsSummaryProviders.reminderCadenceProvider.overrideWith(
            (ref) async => ProgressReminderCadence.monthly,
          ),
          SettingsSummaryProviders.progressBytesProvider.overrideWith(
            (ref) async => 3 * 1024 * 1024,
          ),
        ],
        child: const SettingsScreen(),
      ),
    ),
  );
}

ExerciseDatasetSyncState get _synced => ExerciseDatasetSyncState(
  phase: ExerciseDatasetSyncPhase.synced,
  libraryVersion: 'v1',
  exerciseCount: 1902,
);

/// Phone width, tall enough that every row of the lazy list is built.
Future<void> _pump(WidgetTester tester, Widget widget) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(widget);
}

Finder _inRow(String key, Finder matching) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: matching);

void main() {
  group('SettingsScreen', () {
    testWidgets('shows the designed groups and no Save button', (tester) async {
      await _pump(tester, _wrap(_synced));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.settings), findsOneWidget);
      expect(find.text(AppStrings.appearance), findsOneWidget);
      expect(find.text(AppStrings.appSettings.toUpperCase()), findsOneWidget);
      expect(find.text(AppStrings.aiTabTitle.toUpperCase()), findsOneWidget);
      expect(
        find.text(AppStrings.privacyAndStorage.toUpperCase()),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text(AppStrings.settingsFooter),
        200,
      );
      expect(find.text(AppStrings.settingsFooter), findsOneWidget);
      expect(find.text(AppStrings.saveSettings), findsNothing);
      expect(find.text(AppStrings.featureStatus), findsNothing);
      expect(find.text(AppStrings.profileEdit), findsNothing);
      expect(find.text(AppStrings.exerciseLibraryVersion), findsNothing);
    });

    testWidgets('row values: units, reminders, key, storage', (tester) async {
      await _pump(tester, _wrap(_synced, keyLabel: 'OpenAI'));
      await tester.pumpAndSettle();

      expect(
        _inRow('settings-units-row', find.text(AppStrings.metricUnits)),
        findsOneWidget,
      );
      expect(
        _inRow(
          'settings-reminders-row',
          find.text(AppStrings.progressReminderMonthly),
        ),
        findsOneWidget,
      );
      expect(_inRow('settings-byok-row', find.text('OpenAI')), findsOneWidget);
      expect(
        _inRow(
          'settings-progress-storage',
          find.text(AppStrings.progressSizeMiB('3.0')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('key row reads Not set without a key', (tester) async {
      await _pump(tester, _wrap(_synced));
      await tester.pumpAndSettle();

      expect(
        _inRow(
          'settings-byok-row',
          find.text(AppStrings.programmeTargetsNotSet),
        ),
        findsOneWidget,
      );
    });

    testWidgets('library row shows exercise count and sync status', (
      tester,
    ) async {
      await _pump(tester, _wrap(_synced));
      await tester.pumpAndSettle();

      final row = find.byKey(const ValueKey('settings-library-row'));
      await tester.ensureVisible(row);
      expect(
        _inRow(
          'settings-library-row',
          find.text(AppStrings.exerciseLibraryResults(1902)),
        ),
        findsOneWidget,
      );
      expect(
        _inRow(
          'settings-library-row',
          find.text(AppStrings.exerciseLibrarySynced),
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders never synced status label', (tester) async {
      await _pump(
        tester,
        _wrap(
          const ExerciseDatasetSyncState(
            phase: ExerciseDatasetSyncPhase.neverSynced,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.exerciseLibraryNeverSynced), findsOneWidget);
    });

    testWidgets('renders failed sync label', (tester) async {
      await _pump(
        tester,
        _wrap(
          ExerciseDatasetSyncState(
            phase: ExerciseDatasetSyncPhase.failed,
            failure: const ExerciseDatasetSyncFailure(
              code: 'error',
              message: 'failed',
              retryable: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.exerciseLibrarySyncFailedLabel),
        findsOneWidget,
      );
    });

    testWidgets('hides progress rows when progress media is off', (
      tester,
    ) async {
      await _pump(
        tester,
        _wrap(
          _synced,
          repository: _FakeSettingsRepository(progressMediaEnabled: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('settings-reminders-row')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('settings-progress-storage')),
        findsNothing,
      );
    });

    testWidgets('tapping a toggle row saves straight away', (tester) async {
      final repo = _FakeSettingsRepository();
      await _pump(tester, _wrap(_synced, repository: repo));
      await tester.pumpAndSettle();

      const key = 'settings-notifications-toggle';
      expect(_inRow(key, find.text(AppStrings.settingOn)), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey(key)));
      await tester.pumpAndSettle();

      expect(_inRow(key, find.text(AppStrings.settingOff)), findsOneWidget);
      expect(repo.saved.single.notificationsEnabled, isFalse);
    });

    testWidgets('kept rows toggle and save: timer sound, redaction, crash', (
      tester,
    ) async {
      final repo = _FakeSettingsRepository();
      await _pump(tester, _wrap(_synced, repository: repo));
      await tester.pumpAndSettle();

      for (final key in [
        'settings-timer-sound-toggle',
        'settings-redaction-toggle',
        'settings-diagnostics-toggle',
      ]) {
        final row = find.byKey(ValueKey(key));
        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pumpAndSettle();
      }

      final last = repo.saved.last;
      expect(last.workoutTimerSoundEnabled, isFalse);
      expect(last.redactionStrictMode, isFalse);
      expect(last.crashlyticsEnabled, isFalse);
    });

    testWidgets('units row switches unit and saves', (tester) async {
      final repo = _FakeSettingsRepository();
      await _pump(tester, _wrap(_synced, repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('settings-units-row')));
      await tester.pumpAndSettle();

      expect(repo.saved.single.preferredUnits, PreferredUnit.imperial);
      expect(
        _inRow('settings-units-row', find.text(AppStrings.imperialUnits)),
        findsOneWidget,
      );
    });

    testWidgets('selecting an appearance card saves the theme', (tester) async {
      final repo = _FakeSettingsRepository();
      await _pump(tester, _wrap(_synced, repository: repo));
      await tester.pumpAndSettle();

      final dark = find.byKey(const ValueKey('settings-theme-dark'));
      await tester.tap(dark);
      await tester.pumpAndSettle();

      expect(tester.widget<Semantics>(dark).properties.selected, isTrue);
      expect(repo.saved.single.themeMode, ThemeModeSetting.dark);
    });

    testWidgets('large text: rows stack without overflow', (tester) async {
      await _pump(tester, _wrap(_synced, keyLabel: 'OpenAI', textScale: 2));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(AppStrings.appearance), findsOneWidget);
    });

    testWidgets('shows error state when settings fail to load', (tester) async {
      await _pump(
        tester,
        MaterialApp(
          home: ProviderScope(
            overrides: [
              AppProviders.exerciseDatasetSyncControllerProvider.overrideWith(
                () => _FixedSyncNotifier(_synced),
              ),
              AppProviders.settingsRepositoryProvider.overrideWith(
                (ref) => _FailingSettingsRepository(),
              ),
            ],
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text(AppErrorStrings.settingsLoadFailedMessage),
        findsOneWidget,
      );
      expect(find.text(AppStrings.retry), findsOneWidget);
    });
  });
}
