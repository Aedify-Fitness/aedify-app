import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'dart:async';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/application/custom_exercise_editor_phase.dart';
import 'package:aedify/features/exercise_library/application/custom_exercise_editor_state.dart';
import 'package:aedify/features/exercise_library/application/delete_custom_exercise_use_case.dart';
import 'package:aedify/features/exercise_library/application/load_custom_exercise_draft_use_case.dart';
import 'package:aedify/features/exercise_library/application/save_custom_exercise_use_case.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_draft.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_editor_mode.dart';
import 'package:aedify/features/exercise_library/custom_exercise_strings.dart';
import 'package:aedify/features/exercise_library/data/custom_exercise_media_picker.dart';
import 'package:aedify/features/exercise_library/data/custom_exercise_media_store.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/features/exercise_library/presentation/custom_exercise_editor_screen.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _LoadUseCase implements LoadCustomExerciseDraftUseCase {
  CustomExerciseDraft? draft;
  bool shouldThrow = false;
  int loads = 0;

  Future<CustomExerciseDraft> _load(CustomExerciseDraft fallback) async {
    loads++;
    if (shouldThrow) throw StateError('private load failure');
    return draft ?? fallback;
  }

  @override
  Future<CustomExerciseDraft> createEmptyDraft() => _load(
    const CustomExerciseDraft(
      name: '',
      muscleGroups: {},
      modality: ExerciseModality.strength,
      loggingType: ExerciseLoggingType.repsWeight,
    ),
  );

  @override
  Future<CustomExerciseDraft> loadForEdit(int exerciseId) =>
      _load(_EditorFixture.validDraft);
}

class _SaveUseCase implements SaveCustomExerciseUseCase {
  final created = <CustomExerciseDraft>[];
  final updated = <({int exerciseId, CustomExerciseDraft draft})>[];
  bool shouldThrow = false;
  Object? failure;
  Completer<void>? pending;

  Future<void> _finish() async {
    if (pending != null) await pending!.future;
    if (failure case final error?) throw error;
    if (shouldThrow) throw StateError('private save failure');
  }

  @override
  Future<int> create(CustomExerciseDraft draft) async {
    created.add(draft);
    await _finish();
    return -42;
  }

  @override
  Future<void> update({
    required int exerciseId,
    required CustomExerciseDraft draft,
  }) async {
    updated.add((exerciseId: exerciseId, draft: draft));
    await _finish();
  }
}

class _DeleteUseCase implements DeleteCustomExerciseUseCase {
  final deleted = <int>[];
  bool shouldThrow = false;
  Completer<void>? pending;

  @override
  Future<void> delete(int exerciseId) async {
    deleted.add(exerciseId);
    if (pending != null) await pending!.future;
    if (shouldThrow) throw StateError('private delete failure');
  }
}

class _Picker implements CustomExerciseMediaPicker {
  final picks = <({DemoMediaType type, DemoMediaSource source})>[];
  DemoMediaPickFailure? failure;
  bool cancel = false;

  @override
  Future<CustomExerciseDemoMedia?> pick({
    required DemoMediaType type,
    required DemoMediaSource source,
  }) async {
    picks.add((type: type, source: source));
    if (failure case final error?) throw error;
    if (cancel) return null;
    return CustomExerciseDemoMedia.pending(
      type: type,
      pendingSourcePath:
          '/picker/demo.${type == DemoMediaType.photo ? 'jpg' : 'mp4'}',
    );
  }
}

class _EditorFixture {
  _EditorFixture({
    this.mode = CustomExerciseEditorMode.create,
    this.initialName,
  }) {
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            key: const Key('custom_exercise_test_host'),
            body: Center(
              child: FilledButton(
                key: const Key('open_custom_editor'),
                onPressed: () async {
                  result = await context.pushNamed<bool>('editor');
                  returns++;
                },
                child: const Text(AppStrings.createExercise),
              ),
            ),
          ),
          routes: [
            GoRoute(
              name: 'editor',
              path: 'editor',
              builder: (_, _) => mode == CustomExerciseEditorMode.create
                  ? CustomExerciseEditorScreen.create(initialName: initialName)
                  : const CustomExerciseEditorScreen.edit(exerciseId: -1),
            ),
          ],
        ),
      ],
    );
  }

  static const validDraft = CustomExerciseDraft(
    name: 'Cable Face Pulls',
    muscleGroups: {BodymapBucket.shoulders},
    modality: ExerciseModality.strength,
    loggingType: ExerciseLoggingType.repsWeight,
    equipment: EquipmentTag.cable,
    difficulty: ExerciseDifficulty.beginner,
    steps: ['Keep the cable at eye level.'],
    secondaryMuscleGroups: {BodymapBucket.back},
    mechanic: ExerciseMechanic.isolation,
    isUnilateral: true,
  );
  static final name = find.byKey(const Key('custom_exercise_name_field'));
  static final primary = find.byKey(
    const Key('custom_exercise_primary_action'),
  );
  static final back = find.byKey(const ValueKey('app_page_back'));
  static final deleteAction = find.byKey(
    const Key('custom_exercise_delete_action'),
  );
  static final muscles = find.byKey(
    const ValueKey('custom_exercise_muscles_card'),
  );
  static final demo = find.byKey(const ValueKey('custom_exercise_demo_slot'));
  static final addStep = find.byKey(const ValueKey('custom_exercise_add_step'));
  static Finder key(String value) => find.byKey(ValueKey(value));

  final CustomExerciseEditorMode mode;
  final String? initialName;
  final load = _LoadUseCase();
  final save = _SaveUseCase();
  final delete = _DeleteUseCase();
  final picker = _Picker();
  late final GoRouter router;
  bool? result;
  int returns = 0;

  ({CustomExerciseEditorMode mode, int? exerciseId}) get args => (
    mode: mode,
    exerciseId: mode == CustomExerciseEditorMode.create ? null : -1,
  );

  ProviderContainer container(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(CustomExerciseEditorScreen)),
  );

  CustomExerciseEditorState state(WidgetTester tester) => container(tester)
      .read(AppProviders.customExerciseEditorControllerProvider(args))
      .requireValue;

  Future<void> pump(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double width = 390,
    double scale = 1,
    bool accessible = false,
    PreferredUnit? unit,
  }) async {
    tester.view.physicalSize = Size(width, 884);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.loadCustomExerciseDraftUseCaseProvider.overrideWithValue(
            load,
          ),
          AppProviders.saveCustomExerciseUseCaseProvider.overrideWithValue(
            save,
          ),
          AppProviders.deleteCustomExerciseUseCaseProvider.overrideWithValue(
            delete,
          ),
          AppProviders.customExerciseMediaPickerProvider.overrideWithValue(
            picker,
          ),
          if (unit != null)
            AnalyticsViewProviders.unitsProvider.overrideWithValue(
              AsyncData(unit),
            ),
        ],
        child: MaterialApp.router(
          theme: brightness == Brightness.light
              ? AppTheme.lightTheme
              : AppTheme.darkTheme,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              highContrast: accessible,
              accessibleNavigation: accessible,
              disableAnimations: accessible,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_custom_editor')));
    await tester.pumpAndSettle();
  }

  static Future<void> reveal(WidgetTester tester, Finder finder) async {
    tester.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  static Future<void> tap(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  static TextEditingController textController(
    WidgetTester tester,
    Finder field,
  ) => tester
      .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      )
      .controller;

  static Finder dialogButton(String label) => find.descendant(
    of: find.byType(AppDialog),
    matching: find.widgetWithText(FilledButton, label),
  );

  Future<void> confirmDelete(WidgetTester tester) async {
    await tap(tester, deleteAction);
    await tester.tap(dialogButton(AppStrings.customExerciseDelete));
    await tester.pump();
  }
}

void main() {
  group('CustomExerciseEditorScreen', () {
    testWidgets('create shows the design sections with Save in the header', (
      tester,
    ) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      expect(find.text(CustomExerciseStrings.newTitle), findsOneWidget);
      expect(_EditorFixture.primary, findsOneWidget);
      expect(find.text(CustomExerciseStrings.demoPlaceholder), findsOneWidget);
      expect(find.text(CustomExerciseStrings.demoBadge), findsOneWidget);
      for (final title in [
        CustomExerciseStrings.musclesWorked,
        CustomExerciseStrings.equipment,
        CustomExerciseStrings.howYouLogIt,
        CustomExerciseStrings.instructions,
        CustomExerciseStrings.previewInLibrary,
      ]) {
        await _EditorFixture.reveal(tester, find.text(title.toUpperCase()));
        expect(find.text(title.toUpperCase()), findsOneWidget);
      }
      expect(
        find.text(CustomExerciseStrings.previewNamePlaceholder),
        findsOneWidget,
      );
      expect(_EditorFixture.deleteAction, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('edit shows every stored field and the delete action', (
      tester,
    ) async {
      final fixture = _EditorFixture(mode: CustomExerciseEditorMode.edit);
      await fixture.pump(tester);
      expect(find.text(CustomExerciseStrings.editTitle), findsOneWidget);
      expect(
        _EditorFixture.textController(tester, _EditorFixture.name).text,
        'Cable Face Pulls',
      );
      expect(find.text('Shoulders'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(
        tester
            .widget<Switch>(_EditorFixture.key('custom_exercise_one_side'))
            .value,
        isTrue,
      );
      await _EditorFixture.reveal(
        tester,
        _EditorFixture.key('custom_exercise_step_field_0'),
      );
      expect(find.text('Keep the cable at eye level.'), findsOneWidget);
      await _EditorFixture.reveal(tester, _EditorFixture.deleteAction);
      expect(find.text('Cable · isolation · shoulders'), findsOneWidget);
      expect(_EditorFixture.deleteAction, findsOneWidget);
      expect(
        fixture.state(tester).draft.difficulty,
        ExerciseDifficulty.beginner,
      );
    });

    testWidgets('muscles sheet sets primary and secondary without overlap', (
      tester,
    ) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      await _EditorFixture.tap(tester, _EditorFixture.muscles);
      expect(find.text(CustomExerciseStrings.primaryHint), findsOneWidget);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_secondary_chest'),
      );
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_secondary_triceps'),
      );
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_primary_chest'),
      );
      // Chest moved to primary, so it is no longer offered as secondary.
      expect(
        _EditorFixture.key('custom_exercise_secondary_chest'),
        findsNothing,
      );
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_muscles_done'),
      );
      final draft = fixture.state(tester).draft;
      expect(draft.muscleGroups, {BodymapBucket.chest});
      expect(draft.secondaryMuscleGroups, {BodymapBucket.triceps});
      expect(fixture.state(tester).isDirty, isTrue);
      // Chip in the muscles card, plus the library preview's meta line.
      expect(find.text('Chest'), findsNWidgets(2));
      expect(find.text('Triceps'), findsOneWidget);
    });

    testWidgets('closing the muscles sheet keeps the draft unchanged', (
      tester,
    ) async {
      final fixture = _EditorFixture(mode: CustomExerciseEditorMode.edit);
      await fixture.pump(tester);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_edit_muscles'),
      );
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_primary_quads'),
      );
      await tester.tap(_EditorFixture.key('app_sheet_close'));
      await tester.pumpAndSettle();
      expect(fixture.state(tester).draft.muscleGroups, {
        BodymapBucket.shoulders,
      });
      expect(fixture.state(tester).isDirty, isFalse);
    });

    testWidgets('selection controls update the draft', (tester) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_modality_1'),
      );
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_equipment_barbell'),
      );
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_logging_duration'),
      );
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_mechanic_0'),
      );
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_one_side'),
      );
      final draft = fixture.state(tester).draft;
      expect(draft.modality, ExerciseModality.cardio);
      expect(draft.equipment, EquipmentTag.barbell);
      expect(draft.loggingType, ExerciseLoggingType.duration);
      expect(draft.mechanic, ExerciseMechanic.compound);
      expect(draft.isUnilateral, isTrue);
      expect(find.text('Barbell · compound'), findsOneWidget);
    });

    testWidgets('Distance is the fourth way to log, in the user\'s units', (
      tester,
    ) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester, unit: PreferredUnit.imperial);
      for (final type in ExerciseLoggingType.values) {
        expect(
          _EditorFixture.key('custom_exercise_logging_${type.name}'),
          findsOneWidget,
        );
      }
      expect(find.text(AppStrings.distance), findsOneWidget);
      expect(find.text('440 yd'), findsOneWidget);
      expect(find.text('175 lb × 8'), findsOneWidget);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_logging_distance'),
      );
      expect(
        fixture.state(tester).draft.loggingType,
        ExerciseLoggingType.distance,
      );
    });

    testWidgets('steps can be added, edited and removed', (tester) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      await _EditorFixture.tap(tester, _EditorFixture.addStep);
      await tester.enterText(
        _EditorFixture.key('custom_exercise_step_field_0'),
        'Brace first.',
      );
      await _EditorFixture.tap(tester, _EditorFixture.addStep);
      await tester.enterText(
        _EditorFixture.key('custom_exercise_step_field_1'),
        'Press up.',
      );
      await tester.pumpAndSettle();
      expect(fixture.state(tester).draft.steps, ['Brace first.', 'Press up.']);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_step_remove_0'),
      );
      expect(fixture.state(tester).draft.steps, ['Press up.']);
      expect(
        _EditorFixture.textController(
          tester,
          _EditorFixture.key('custom_exercise_step_field_0'),
        ).text,
        'Press up.',
      );
    });

    testWidgets('validation shows field errors and does not save', (
      tester,
    ) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      await tester.tap(_EditorFixture.primary);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.customExerciseMissingFields), findsOneWidget);
      expect(find.text(AppStrings.customExerciseNameRequired), findsOneWidget);
      expect(
        find.text(AppStrings.customExerciseMuscleGroupRequired),
        findsOneWidget,
      );
      expect(fixture.save.created, isEmpty);
    });

    testWidgets('demo photo is picked, previewed in the draft and removed', (
      tester,
    ) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      await _EditorFixture.tap(tester, _EditorFixture.demo);
      expect(
        find.text(CustomExerciseStrings.demoSheetSubtitle),
        findsOneWidget,
      );
      expect(_EditorFixture.key('custom_exercise_demo_remove'), findsNothing);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_demo_choosePhoto'),
      );
      expect(fixture.picker.picks.single, (
        type: DemoMediaType.photo,
        source: DemoMediaSource.gallery,
      ));
      expect(
        fixture.state(tester).draft.demoMedia,
        const CustomExerciseDemoMedia.pending(
          type: DemoMediaType.photo,
          pendingSourcePath: '/picker/demo.jpg',
        ),
      );
      await _EditorFixture.tap(tester, _EditorFixture.demo);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_demo_remove'),
      );
      expect(fixture.state(tester).draft.demoMedia, isNull);
    });

    testWidgets('demo video records from the camera', (tester) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      await _EditorFixture.tap(tester, _EditorFixture.demo);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_demo_recordVideo'),
      );
      expect(fixture.picker.picks.single, (
        type: DemoMediaType.video,
        source: DemoMediaSource.camera,
      ));
      expect(fixture.state(tester).draft.demoMedia?.type, DemoMediaType.video);
      expect(_EditorFixture.key('custom_exercise_demo_video'), findsOneWidget);
    });

    for (final (failure, message) in [
      (DemoMediaPickFailure.denied, CustomExerciseStrings.demoDenied),
      (DemoMediaPickFailure.tooLarge, CustomExerciseStrings.demoTooLarge),
      (DemoMediaPickFailure.unavailable, CustomExerciseStrings.demoUnavailable),
    ]) {
      testWidgets('picker ${failure.name} explains and keeps the draft', (
        tester,
      ) async {
        final fixture = _EditorFixture();
        fixture.picker.failure = failure;
        await fixture.pump(tester);
        await _EditorFixture.tap(tester, _EditorFixture.demo);
        await _EditorFixture.tap(
          tester,
          _EditorFixture.key('custom_exercise_demo_takePhoto'),
        );
        expect(find.text(message), findsOneWidget);
        expect(fixture.state(tester).draft.demoMedia, isNull);
        expect(fixture.state(tester).isDirty, isFalse);
      });
    }

    testWidgets('cancelling the picker changes nothing', (tester) async {
      final fixture = _EditorFixture();
      fixture.picker.cancel = true;
      await fixture.pump(tester);
      await _EditorFixture.tap(tester, _EditorFixture.demo);
      await _EditorFixture.tap(
        tester,
        _EditorFixture.key('custom_exercise_demo_chooseVideo'),
      );
      expect(fixture.state(tester).draft.demoMedia, isNull);
      expect(fixture.state(tester).isDirty, isFalse);
    });

    testWidgets('dirty back confirms once and preserves cancellation', (
      tester,
    ) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      await tester.enterText(_EditorFixture.name, 'Tempo Squat');
      await tester.pumpAndSettle();
      await _EditorFixture.tap(tester, _EditorFixture.back);
      expect(find.byType(AppDialog), findsOneWidget);
      expect(
        find.text(AppStrings.customExerciseUnsavedChanges),
        findsOneWidget,
      );
      await tester.tap(_EditorFixture.dialogButton(DialogStrings.keepEditing));
      await tester.pumpAndSettle();
      expect(fixture.state(tester).draft.name, 'Tempo Squat');
      expect(fixture.returns, 0);
      await tester.tap(_EditorFixture.back);
      await tester.pumpAndSettle();
      await tester.tap(
        _EditorFixture.dialogButton(AppStrings.customExerciseDiscard),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CustomExerciseEditorScreen), findsNothing);
      expect(fixture.returns, 1);
      expect(fixture.result, isNull);
    });

    testWidgets('a name from search fills the field but is not an edit', (
      tester,
    ) async {
      final fixture = _EditorFixture(initialName: 'Zercher squat');
      await fixture.pump(tester);
      expect(
        _EditorFixture.textController(tester, _EditorFixture.name).text,
        'Zercher squat',
      );
      await tester.tap(_EditorFixture.back);
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      expect(fixture.returns, 1);
    });

    testWidgets('clean back returns without a discard dialog', (tester) async {
      final fixture = _EditorFixture();
      await fixture.pump(tester);
      await tester.tap(_EditorFixture.back);
      await tester.pumpAndSettle();
      expect(find.byType(CustomExerciseEditorScreen), findsNothing);
      expect(find.byType(AppDialog), findsNothing);
      expect(fixture.returns, 1);
    });

    for (final mode in CustomExerciseEditorMode.values) {
      testWidgets('successful ${mode.name} saves once and Done returns true', (
        tester,
      ) async {
        final fixture = _EditorFixture(mode: mode);
        fixture.load.draft = _EditorFixture.validDraft;
        await fixture.pump(tester);
        await tester.tap(_EditorFixture.primary);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.customExerciseSaved), findsOneWidget);
        final saved = mode == CustomExerciseEditorMode.create
            ? fixture.save.created.single
            : fixture.save.updated.single.draft;
        expect(saved.secondaryMuscleGroups, {BodymapBucket.back});
        expect(saved.mechanic, ExerciseMechanic.isolation);
        expect(saved.isUnilateral, isTrue);
        await tester.tap(find.widgetWithText(FilledButton, AppStrings.done));
        await tester.pumpAndSettle();
        expect(fixture.result, isTrue);
        expect(fixture.returns, 1);
      });
    }

    testWidgets('save failure keeps input and Retry repeats save only', (
      tester,
    ) async {
      final fixture = _EditorFixture();
      fixture.load.draft = _EditorFixture.validDraft;
      fixture.save.shouldThrow = true;
      await fixture.pump(tester);
      await tester.tap(_EditorFixture.primary);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.customExerciseSaveFailed), findsOneWidget);
      expect(find.textContaining('private save failure'), findsNothing);
      fixture.save.shouldThrow = false;
      await _EditorFixture.tap(tester, find.text(AppStrings.retry));
      expect(fixture.save.created.length, 2);
      expect(find.text(AppStrings.customExerciseSaved), findsOneWidget);
    });

    for (final (failure, message) in [
      (CustomExerciseMediaFailure.tooLarge, CustomExerciseStrings.demoTooLarge),
      (
        CustomExerciseMediaFailure.unreadable,
        CustomExerciseStrings.demoSaveFailed,
      ),
    ]) {
      testWidgets('demo media ${failure.name} on save explains why', (
        tester,
      ) async {
        final fixture = _EditorFixture();
        fixture.load.draft = _EditorFixture.validDraft;
        fixture.save.failure = failure;
        await fixture.pump(tester);
        await tester.tap(_EditorFixture.primary);
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
      });
    }

    testWidgets('delete cancellation is harmless and confirmation exits true', (
      tester,
    ) async {
      final fixture = _EditorFixture(mode: CustomExerciseEditorMode.edit);
      await fixture.pump(tester);
      await _EditorFixture.tap(tester, _EditorFixture.deleteAction);
      await tester.tap(_EditorFixture.dialogButton(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(fixture.delete.deleted, isEmpty);
      await fixture.confirmDelete(tester);
      await tester.pumpAndSettle();
      expect(fixture.delete.deleted, [-1]);
      expect(fixture.save.updated, isEmpty);
      expect(fixture.result, isTrue);
      expect(fixture.returns, 1);
    });

    testWidgets('delete failure Retry repeats delete and never saves', (
      tester,
    ) async {
      final fixture = _EditorFixture(mode: CustomExerciseEditorMode.edit);
      fixture.delete.shouldThrow = true;
      await fixture.pump(tester);
      await fixture.confirmDelete(tester);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.customExerciseDeleteFailed), findsOneWidget);
      fixture.delete.shouldThrow = false;
      await _EditorFixture.tap(tester, find.text(AppStrings.retry));
      expect(fixture.delete.deleted, [-1, -1]);
      expect(fixture.save.updated, isEmpty);
      expect(fixture.result, isTrue);
    });

    testWidgets('saving blocks edits, exit and duplicate saves', (
      tester,
    ) async {
      final fixture = _EditorFixture(mode: CustomExerciseEditorMode.edit);
      final pending = Completer<void>();
      fixture.save.pending = pending;
      await fixture.pump(tester);
      await tester.tap(_EditorFixture.primary);
      await tester.pump(const Duration(milliseconds: 400));
      expect(fixture.state(tester).phase, CustomExerciseEditorPhase.saving);
      expect(
        tester.widget<FilledButton>(_EditorFixture.primary).onPressed,
        isNull,
      );
      await tester.tap(_EditorFixture.primary, warnIfMissed: false);
      await tester.tap(_EditorFixture.back);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(fixture.returns, 0);
      expect(find.byType(AppDialog), findsNothing);
      expect(fixture.save.updated.length, 1);
      pending.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('load errors stay sanitized and Retry reloads the same mode', (
      tester,
    ) async {
      final fixture = _EditorFixture(mode: CustomExerciseEditorMode.edit);
      fixture.load.shouldThrow = true;
      await fixture.pump(tester);
      expect(find.text(AppStrings.customExerciseLoadFailed), findsOneWidget);
      expect(find.textContaining('private load failure'), findsNothing);
      fixture.load.shouldThrow = false;
      await tester.tap(find.text(AppStrings.retry));
      await tester.pumpAndSettle();
      expect(
        _EditorFixture.textController(tester, _EditorFixture.name).text,
        'Cable Face Pulls',
      );
    });

    for (final brightness in Brightness.values) {
      testWidgets('320px and 2x text keep every control usable in '
          '${brightness.name}', (tester) async {
        final fixture = _EditorFixture(mode: CustomExerciseEditorMode.edit);
        await fixture.pump(
          tester,
          brightness: brightness,
          width: 320,
          scale: 2,
          accessible: true,
        );
        expect(tester.takeException(), isNull);
        for (final key in [
          'custom_exercise_modality_2',
          'custom_exercise_equipment_barbell',
          'custom_exercise_logging_repsOnly',
          'custom_exercise_mechanic_0',
          'custom_exercise_one_side',
          'custom_exercise_add_step',
        ]) {
          await _EditorFixture.tap(tester, _EditorFixture.key(key));
          expect(tester.takeException(), isNull);
        }
        await _EditorFixture.tap(tester, _EditorFixture.muscles);
        await _EditorFixture.tap(
          tester,
          _EditorFixture.key('custom_exercise_muscles_done'),
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        await _EditorFixture.reveal(tester, _EditorFixture.deleteAction);
        expect(_EditorFixture.deleteAction.hitTestable(), findsOneWidget);
        expect(_EditorFixture.primary.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
