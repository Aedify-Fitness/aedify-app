import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo extends Fake implements ExerciseRepository {
  @override
  Future<List<ExerciseListItem>> searchExercises(
    ExerciseFilterState filters,
  ) async => const [];
}

void main() {
  ProviderContainer containerWith(Set<BodymapBucket> muscles) {
    final container = ProviderContainer(
      overrides: [
        AppProviders.appDatabaseProvider.overrideWith((ref) {
          final db = AppDatabase(NativeDatabase.memory());
          ref.onDispose(db.close);
          return db;
        }),
        AppProviders.exerciseRepositoryProvider.overrideWithValue(_Repo()),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(AppProviders.exerciseSearchControllerProvider.notifier)
        .updateFilters(ExerciseFilterState(muscles: muscles));
    return container;
  }

  final provider = AppProviders.bodymapSelectionControllerProvider;

  test('starts on the front with nothing chosen', () {
    final container = containerWith(const {});
    final state = container.read(provider);
    expect(state.side, BodymapViewSide.front);
    expect(state.selected, isEmpty);
  });

  test('starts from the Library muscles, on the back if only back ones', () {
    var container = containerWith({BodymapBucket.glutes});
    expect(container.read(provider).side, BodymapViewSide.back);
    expect(container.read(provider).selected, {BodymapBucket.glutes});

    container = containerWith({BodymapBucket.glutes, BodymapBucket.chest});
    expect(container.read(provider).side, BodymapViewSide.front);
  });

  test('toggle adds and removes muscles; clear empties them', () {
    final container = containerWith(const {});
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    final controller = container.read(provider.notifier);

    controller.toggle(BodymapBucket.chest);
    controller.toggle(BodymapBucket.back);
    expect(container.read(provider).selected, {
      BodymapBucket.chest,
      BodymapBucket.back,
    });

    controller.toggle(BodymapBucket.chest);
    expect(container.read(provider).selected, {BodymapBucket.back});

    controller.clear();
    expect(container.read(provider).selected, isEmpty);
  });

  test('flip and setSide change the side and keep the choice', () {
    final container = containerWith(const {});
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    final controller = container.read(provider.notifier);
    controller.toggle(BodymapBucket.chest);

    controller.flip();
    expect(container.read(provider).side, BodymapViewSide.back);
    controller.flip();
    expect(container.read(provider).side, BodymapViewSide.front);
    controller.setSide(BodymapViewSide.back);
    expect(container.read(provider).side, BodymapViewSide.back);
    expect(container.read(provider).selected, {BodymapBucket.chest});
  });
}
