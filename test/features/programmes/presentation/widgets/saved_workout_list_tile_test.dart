import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/saved_workout_list_tile.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SavedWorkoutListItem _item({
  SavedWorkoutStatus status = SavedWorkoutStatus.active,
  bool favourite = false,
  String focus = 'Strength',
  DateTime? lastRunAt,
}) => SavedWorkoutListItem(
  id: 'upper',
  name: 'Upper A',
  status: status,
  exerciseCount: 6,
  updatedAt: DateTime(2026, 12, 1),
  modalities: const [],
  focus: focus,
  estimatedDurationMinutes: 55,
  supersetCount: 2,
  muscleGroups: const ['Chest', 'Back', 'Shoulders'],
  isFavorite: favourite,
  lastRunAt: lastRunAt,
);

Future<List<Object>> _pump(
  WidgetTester tester,
  SavedWorkoutListItem item, {
  DateTime? now,
}) async {
  final events = <Object>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SavedWorkoutListTile(
          item: item,
          now: now,
          onTap: () => events.add('open'),
          onAction: events.add,
        ),
      ),
    ),
  );
  return events;
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip(AppStrings.workoutOptions));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows name, focus tag, meta line and muscle chips', (
    tester,
  ) async {
    await _pump(
      tester,
      _item(lastRunAt: DateTime(2026, 12, 17, 9)),
      now: DateTime(2026, 12, 19, 12),
    );

    expect(find.text('Upper A'), findsOneWidget);
    expect(find.text('Strength'), findsOneWidget);
    expect(
      find.text('6 exercises · 2 supersets · ~55 min · last run Thu'),
      findsOneWidget,
    );
    expect(find.byType(AppQuietChip), findsNWidgets(3));
    expect(
      find.byKey(const ValueKey('saved_workout_star_upper')),
      findsNothing,
    );
  });

  testWidgets('favourite workouts show a star', (tester) async {
    await _pump(tester, _item(favourite: true));
    expect(
      find.byKey(const ValueKey('saved_workout_star_upper')),
      findsOneWidget,
    );
  });

  testWidgets('tapping the card opens the workout', (tester) async {
    final events = await _pump(tester, _item());
    await tester.tap(find.text('Upper A'));
    expect(events, ['open']);
  });

  testWidgets('active workout menu offers favourite, edit, archive, delete', (
    tester,
  ) async {
    final events = await _pump(tester, _item());
    await _openMenu(tester);
    expect(find.text(PlanStrings.addToFavourites), findsOneWidget);
    expect(find.text(AppStrings.editWorkout), findsOneWidget);
    expect(find.text(AppStrings.archiveWorkout), findsOneWidget);
    expect(find.text(AppStrings.deleteWorkout), findsOneWidget);
    expect(find.text(PlanStrings.restoreWorkout), findsNothing);

    await tester.tap(find.text(PlanStrings.addToFavourites));
    await tester.pumpAndSettle();
    expect(events, [SavedWorkoutCardAction.favourite]);
  });

  testWidgets('favourite menu item reads Remove when already starred', (
    tester,
  ) async {
    await _pump(tester, _item(favourite: true));
    await _openMenu(tester);
    expect(find.text(PlanStrings.removeFromFavourites), findsOneWidget);
  });

  testWidgets('archived workout shows Archived tag and Restore', (
    tester,
  ) async {
    final events = await _pump(
      tester,
      _item(status: SavedWorkoutStatus.archived),
    );
    expect(find.text(PlanStrings.archived), findsOneWidget);
    await _openMenu(tester);
    expect(find.text(PlanStrings.addToFavourites), findsNothing);
    expect(find.text(AppStrings.archiveWorkout), findsNothing);
    await tester.tap(find.text(PlanStrings.restoreWorkout));
    await tester.pumpAndSettle();
    expect(events, [SavedWorkoutCardAction.restore]);
  });

  group('PlanStrings.lastRunDay', () {
    final now = DateTime(2026, 12, 19, 12);
    test('today', () {
      expect(PlanStrings.lastRunDay(DateTime(2026, 12, 19, 7), now), 'today');
    });
    test('weekday within the last week', () {
      expect(PlanStrings.lastRunDay(DateTime(2026, 12, 14), now), 'Mon');
    });
    test('date when older', () {
      expect(PlanStrings.lastRunDay(DateTime(2026, 12, 1), now), '1 Dec');
    });
  });

  test('meta line omits empty parts', () {
    expect(
      PlanStrings.savedWorkoutMeta(
        exercises: 1,
        supersets: 0,
        minutes: null,
        lastRun: null,
      ),
      '1 exercise',
    );
  });
}
