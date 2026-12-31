import 'dart:async';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/notifications/application/training_reminder_controller.dart';
import 'package:aedify/features/notifications/data/training_reminder_scheduler.dart';
import 'package:aedify/features/notifications/domain/training_reminder.dart';
import 'package:aedify/features/notifications/domain/training_reminder_planner.dart';
import 'package:aedify/features/notifications/notification_strings.dart';
import 'package:aedify/features/notifications/presentation/training_reminders_screen.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/features/plateau_detection/domain/plateau_evaluation.dart';
import 'package:aedify/features/programmes/domain/programme_draft.dart';
import 'package:aedify/features/programmes/domain/programme_exercise_draft.dart';
import 'package:aedify/features/programmes/domain/programme_workout_template_draft.dart';
import 'package:aedify/shared/domain/creation_method.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/domain/workout_source.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Scheduler implements TrainingReminderScheduler {
  bool allowed = true;
  bool asked = false;
  List<PlannedReminder> scheduled = [];
  final shown = <TrainingReminderType>[];

  @override
  Stream<TrainingReminderType> get taps => const Stream.empty();

  @override
  Future<bool> permission({bool request = false}) async {
    asked = asked || request;
    return allowed;
  }

  @override
  Future<void> replace(List<PlannedReminder> reminders) async =>
      scheduled = reminders;

  @override
  Future<void> show(TrainingReminderType type) async => shown.add(type);
}

void main() {
  const all = TrainingReminderSettings(
    enabled: {
      TrainingReminderType.workout,
      TrainingReminderType.streak,
      TrainingReminderType.deload,
      TrainingReminderType.plateau,
    },
  );
  // A Monday morning, before the default reminder time.
  final now = DateTime(2027, 1, 4, 7);
  DateTime day(int offset) => DateTime.utc(2027, 1, 4 + offset);

  group('planning', () {
    List<PlannedReminder> plan(
      TrainingReminderContext context, {
      TrainingReminderSettings settings = all,
      DateTime? at,
    }) => TrainingReminderPlanner.plan(
      settings: settings,
      context: context,
      now: at ?? now,
    );

    test('each reminder lands at its own time', () {
      final planned = plan(
        TrainingReminderContext(
          workoutDays: {day(0), day(3)},
          deloadStarts: [day(7)],
          streak: 4,
        ),
      );
      expect(planned, [
        PlannedReminder(
          type: TrainingReminderType.workout,
          at: DateTime(2027, 1, 4, 8),
        ),
        PlannedReminder(
          type: TrainingReminderType.streak,
          at: DateTime(2027, 1, 4, 19),
        ),
        PlannedReminder(
          type: TrainingReminderType.workout,
          at: DateTime(2027, 1, 7, 8),
        ),
        PlannedReminder(
          type: TrainingReminderType.deload,
          at: DateTime(2027, 1, 10, 18),
        ),
      ]);
    });

    test('a finished day, a rest day and a past time are left out', () {
      final trained = plan(
        TrainingReminderContext(
          workoutDays: {day(0)},
          streak: 3,
          trainedToday: true,
          isRestDay: (value) => value == day(1),
        ),
      );
      expect(trained, [
        PlannedReminder(
          type: TrainingReminderType.streak,
          at: DateTime(2027, 1, 6, 19),
        ),
      ]);
      expect(
        plan(
          TrainingReminderContext(workoutDays: {day(0)}, streak: 1),
          at: DateTime(2027, 1, 4, 9),
        ),
        isEmpty,
      );
    });

    test('nothing goes past two weeks, and off means off', () {
      final context = TrainingReminderContext(
        workoutDays: {for (var i = 0; i < 60; i++) day(i)},
        streak: 9,
      );
      expect(
        plan(
          context,
        ).where((reminder) => reminder.type == TrainingReminderType.workout),
        hasLength(TrainingReminderPlanner.horizonDays),
      );
      expect(
        plan(context, settings: const TrainingReminderSettings()),
        isEmpty,
      );
    });
  });

  test('settings survive saving; damaged text turns everything off', () {
    final custom = all.copyWith(minutes: 390);
    expect(TrainingReminderSettings.decode(custom.encode()), custom);
    for (final text in [null, '', '[]', '{"enabled":1,"minutes":-4}']) {
      expect(
        TrainingReminderSettings.decode(text),
        const TrainingReminderSettings(),
      );
    }
  });

  test('only its own notifications count as taps', () {
    TrainingReminderType? decode(String? payload) =>
        LocalTrainingReminderScheduler.decode(
          NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotification,
            payload: payload,
          ),
        );
    expect(decode('training:plateau'), TrainingReminderType.plateau);
    expect(decode('checkin:1:2'), isNull);
    expect(decode('training:other'), isNull);
    expect(decode(null), isNull);
  });

  group('with stored data', () {
    late AppDatabase db;
    late _Scheduler scheduler;
    late StreamController<List<PlateauEvaluation>> plateaus;
    late ProviderContainer container;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      scheduler = _Scheduler();
      plateaus = StreamController.broadcast();
      container = ProviderContainer(
        overrides: [
          AppProviders.appDatabaseProvider.overrideWithValue(db),
          TrainingReminderProviders.scheduler.overrideWithValue(scheduler),
          PlateauProviders.clockProvider.overrideWithValue(() => now),
          PlateauProviders.evaluationsProvider.overrideWith((ref) async* {
            yield const <PlateauEvaluation>[];
            yield* plateaus.stream;
          }),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await plateaus.close();
      await db.close();
    });

    Future<void> saveProgramme({String? startDate}) async {
      await container
          .read(AppProviders.programmeRepositoryProvider)
          .saveProgramme(
            ProgrammeDraft(
              id: 'p',
              name: 'Base',
              source: WorkoutSource.manual,
              creationMethod: CreationMethod.manual,
              status: ProgramStatus.active,
              active: true,
              goalTags: const {},
              equipment: const {},
              weeksTotal: 2,
              daysPerWeek: 2,
              weekSlotDayIndices: const [
                [0, 3],
                [0, 3],
              ],
              weekSlotTemplateIds: const [
                ['t', 't'],
                ['t', 't'],
              ],
              templates: const [
                ProgrammeWorkoutTemplateDraft(
                  id: 't',
                  templateKey: 't',
                  name: 'Push',
                  sortOrder: 0,
                  exercises: [
                    ProgrammeExerciseDraft(
                      id: 'e',
                      exerciseId: 1,
                      sortOrder: 0,
                      sets: [],
                    ),
                  ],
                ),
              ],
            ),
          );
      await (db.update(db.programWeeks)
            ..where((row) => row.weekNumber.equals(2)))
          .write(const ProgramWeeksCompanion(weekType: Value('deload')));
      await db
          .update(db.programs)
          .write(ProgramsCompanion(startDateLocal: Value(startDate)));
    }

    test('reads workout days and the deload week from the programme', () async {
      await saveProgramme();
      final reader = container.read(TrainingReminderProviders.reader);
      var context = await reader.read(now);
      expect(context.workoutDays, {day(0), day(3), day(7), day(10)});
      expect(context.deloadStarts, [day(7)]);
      expect(context.isRestDay(day(1)), isTrue);
      expect(context.isRestDay(day(3)), isFalse);

      await saveProgramme(startDate: '2027-01-06');
      context = await reader.read(now);
      expect(context.workoutDays, {day(2), day(5), day(9), day(12)});
    });

    test('switching one on asks permission and schedules only it', () async {
      await saveProgramme();
      final provider = TrainingReminderProviders.controller;
      container.listen(provider, (_, _) {});
      expect(
        (await container.read(provider.future)).status,
        TrainingReminderStatus.off,
      );
      expect(scheduler.asked, isFalse);

      final controller = container.read(provider.notifier);
      await controller.setEnabled(TrainingReminderType.workout, on: true);
      expect(scheduler.asked, isTrue);
      expect(scheduler.scheduled.map((reminder) => reminder.type).toSet(), {
        TrainingReminderType.workout,
      });

      scheduler.allowed = false;
      await controller.refresh();
      expect(
        container.read(provider).requireValue.status,
        TrainingReminderStatus.permissionDenied,
      );
      expect(scheduler.scheduled, isEmpty);

      scheduler.allowed = true;
      await controller.setEnabled(TrainingReminderType.workout, on: false);
      expect(scheduler.scheduled, isEmpty);
    });

    test('a stalled lift alerts once, until it stalls again', () async {
      final provider = TrainingReminderProviders.controller;
      container.listen(provider, (_, _) {});
      container.listen(PlateauProviders.evaluationsProvider, (_, _) {});
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      List<PlateauEvaluation> stalled(Set<int> ids) => [
        for (final id in ids)
          PlateauEvaluation(
            exerciseId: id,
            outcome: PlateauOutcome.plateau,
            qualifyingSessions: 4,
            recentSessions: const [],
          ),
      ];

      await controller.onPlateaus(stalled({1}));
      expect(scheduler.shown, isEmpty, reason: 'switched off');

      await controller.setEnabled(TrainingReminderType.plateau, on: true);
      await controller.onPlateaus(stalled({1}));
      await controller.onPlateaus(stalled({1}));
      expect(scheduler.shown, hasLength(1));
      await controller.onPlateaus(stalled({}));
      await controller.onPlateaus(stalled({1, 2}));
      expect(scheduler.shown, hasLength(2));
    });

    testWidgets('the page explains blocked notifications', (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      scheduler.allowed = false;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const TrainingRemindersScreen(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(NotificationStrings.permissionDenied), findsNothing);
      await tester.tap(find.byKey(const ValueKey('training_reminder_workout')));
      await tester.pumpAndSettle();
      expect(find.text(NotificationStrings.permissionDenied), findsOneWidget);
      expect(
        find.byKey(const ValueKey('training_reminder_time')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      container.dispose();
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
