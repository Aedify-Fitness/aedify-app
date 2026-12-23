import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/presentation/bodymap_screen.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/features/exercise_library/application/exercise_browse_providers.dart';
import 'package:aedify/features/exercise_library/data/exercise_browse_repository.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Every exercise works one muscle; searches return those working any of
/// the chosen ones.
class _Repo extends Fake implements ExerciseRepository {
  final searches = <ExerciseFilterState>[];

  @override
  Future<List<ExerciseListItem>> searchExercises(
    ExerciseFilterState filters,
  ) async {
    searches.add(filters);
    return [
      for (final (i, bucket) in BodymapBucket.values.indexed)
        if (filters.muscles.isEmpty || filters.muscles.contains(bucket))
          for (var n = 0; n <= i; n++)
            ExerciseListItem(
              id: i * 100 + n,
              name: '${bucket.label} $n',
              difficulty: null,
              muscleGroups: {bucket},
              modality: ExerciseModality.strength,
              equipment: null,
              isFavorite: false,
              isSubstitutedOut: false,
            ),
    ];
  }
}

class _Browse extends Fake implements ExerciseBrowseRepository {
  @override
  Future<MuscleOverlap> muscleOverlap(Set<BodymapBucket> muscles) async =>
      muscles.contains(BodymapBucket.chest)
      ? const MuscleOverlap(
          total: 20,
          counts: {BodymapBucket.triceps: 12, BodymapBucket.core: 1},
        )
      : MuscleOverlap.empty;
}

void main() {
  late _Repo repo;
  late ProviderContainer container;

  Future<void> pump(WidgetTester tester, {ExerciseFilterState? filters}) async {
    repo = _Repo();
    container = ProviderContainer(
      overrides: [
        AppProviders.exerciseRepositoryProvider.overrideWithValue(repo),
        ExerciseBrowseProviders.repositoryProvider.overrideWithValue(_Browse()),
      ],
    );
    addTearDown(container.dispose);
    if (filters != null) {
      container
          .read(AppProviders.exerciseSearchControllerProvider.notifier)
          .updateFilters(filters);
    }
    final router = GoRouter(
      initialLocation: '/library',
      routes: [
        GoRoute(
          path: '/library',
          name: 'library',
          builder: (_, _) => const Scaffold(body: Text('library')),
          routes: [
            GoRoute(path: 'map', builder: (_, _) => const BodymapScreen()),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    router.push('/library/map');
    await tester.pumpAndSettle();
  }

  BodymapFigure figure(WidgetTester tester) =>
      tester.widget<BodymapFigure>(find.byType(BodymapFigure));

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('opens on the front with nothing chosen', (tester) async {
    await pump(tester);

    expect(find.text('Browse by muscle'), findsOneWidget);
    expect(find.byKey(const ValueKey('bodymap_figure_front')), findsOneWidget);
    expect(find.text('Tap a muscle or pick one below'), findsOneWidget);
    expect(find.byKey(const ValueKey('bodymap_clear')), findsNothing);
    expect(find.byKey(const ValueKey('bodymap_chip_chest')), findsOneWidget);
    expect(find.byKey(const ValueKey('bodymap_chip_glutes')), findsNothing);
  });

  testWidgets('chips pick several muscles and show also-worked ones', (
    tester,
  ) async {
    await pump(tester);

    await tapKey(tester, 'bodymap_chip_chest');
    await tapKey(tester, 'bodymap_chip_biceps');

    expect(find.text('Selected: Chest, Biceps'), findsOneWidget);
    expect(figure(tester).primary, {BodymapBucket.chest, BodymapBucket.biceps});
    // Triceps is in 12 of 20 matches; core in 1 of 20, under 1 in 10.
    expect(figure(tester).secondary, {BodymapBucket.triceps});
    // Chest has 1 exercise, biceps 4.
    expect(find.text('Show 5 exercises'), findsOneWidget);

    await tapKey(tester, 'bodymap_chip_chest');
    expect(find.text('Selected: Biceps'), findsOneWidget);
    expect(figure(tester).secondary, isEmpty);
  });

  testWidgets('flip and tabs switch sides and keep the choice', (tester) async {
    await pump(tester);
    await tapKey(tester, 'bodymap_chip_chest');

    await tapKey(tester, 'bodymap_flip');
    expect(find.byKey(const ValueKey('bodymap_figure_back')), findsOneWidget);
    expect(find.byKey(const ValueKey('bodymap_chip_glutes')), findsOneWidget);
    await tapKey(tester, 'bodymap_chip_glutes');
    expect(find.text('Selected: Chest, Glutes'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tapKey(tester, 'bodymap_side_0');
    expect(find.byKey(const ValueKey('bodymap_figure_front')), findsOneWidget);
  });

  testWidgets('tapping a muscle on the figure toggles it', (tester) async {
    await pump(tester);
    final box = find.byType(BodymapFigure);
    await tester.ensureVisible(box);
    await tester.pumpAndSettle();
    final rect = tester.getRect(box);
    // Chest sits around (118, 110) in the 300 × 600 front drawing, which
    // fills the figure's height.
    final scale = rect.height / 600;
    final chest =
        rect.center + Offset((118 - 150) * scale, (110 - 300) * scale);

    await tester.tapAt(chest);
    await tester.pumpAndSettle();
    expect(figure(tester).primary, {BodymapBucket.chest});

    await tester.tapAt(chest);
    await tester.pumpAndSettle();
    expect(figure(tester).primary, isEmpty);
  });

  testWidgets('Clear empties the choice', (tester) async {
    await pump(tester);
    await tapKey(tester, 'bodymap_chip_chest');
    await tapKey(tester, 'bodymap_clear');

    expect(figure(tester).primary, isEmpty);
    expect(find.text('Tap a muscle or pick one below'), findsOneWidget);
  });

  testWidgets('Show applies the muscles to the Library in place of a chip', (
    tester,
  ) async {
    await pump(
      tester,
      filters: const ExerciseFilterState(
        muscleGroup: BodymapBucket.quads,
        modality: ExerciseModality.cardio,
      ),
    );
    await tapKey(tester, 'bodymap_chip_chest');
    await tapKey(tester, 'bodymap_show');

    expect(find.text('library'), findsOneWidget);
    final filters = container
        .read(AppProviders.exerciseSearchControllerProvider)
        .filters;
    expect(filters.muscles, {BodymapBucket.chest});
    expect(filters.muscleGroup, isNull);
    expect(filters.modality, isNull);
  });

  testWidgets('reopens with the Library body-map muscles chosen', (
    tester,
  ) async {
    await pump(
      tester,
      filters: const ExerciseFilterState(muscles: {BodymapBucket.glutes}),
    );

    // Glutes are only on the back, so the back shows first.
    expect(find.byKey(const ValueKey('bodymap_figure_back')), findsOneWidget);
    expect(find.text('Selected: Glutes'), findsOneWidget);
  });
}
