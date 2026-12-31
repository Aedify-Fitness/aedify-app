import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/core/storage/preferences_service.dart';
import 'package:aedify/features/bodymap/application/bodymap_body_provider.dart';
import 'package:aedify/features/bodymap/domain/bodymap_body.dart';
import 'package:aedify/features/exercise_library/application/exercise_view_choice_controller.dart';
import 'package:aedify/features/exercise_library/domain/exercise_view_choice.dart';
import 'package:aedify/shared/domain/exercise_video_angle.dart';
import 'package:aedify/shared/domain/exercise_video_gender.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Preferences implements PreferencesService {
  final values = <PreferenceKey, String>{};

  @override
  Future<String?> getString(PreferenceKey key) async => values[key];

  @override
  Future<void> setString(PreferenceKey key, String value) async =>
      values[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Preferences preferences;
  setUp(() => preferences = _Preferences());

  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [
        AppProviders.preferencesServiceProvider.overrideWithValue(preferences),
        BodymapBodyProvider.body.overrideWithValue(BodymapBody.female),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<ExerciseViewChoice> read(ProviderContainer container, int id) async {
    final provider = ExerciseViewChoiceController.provider(id);
    container.listen(provider, (_, _) {});
    await pumpEventQueue();
    return container.read(provider);
  }

  test('starts from the profile and remembers each exercise', () async {
    const choice = ExerciseViewChoice(
      gender: ExerciseVideoGender.male,
      angle: ExerciseVideoAngle.side,
    );
    final first = container();
    expect(
      await read(first, 7),
      const ExerciseViewChoice(gender: ExerciseVideoGender.female),
    );
    await first
        .read(ExerciseViewChoiceController.provider(7).notifier)
        .choose(choice);

    final restarted = container();
    expect(await read(restarted, 7), choice);
    expect((await read(restarted, 8)).gender, ExerciseVideoGender.female);
  });

  test('damaged saved text falls back to the default', () async {
    preferences.values[PreferenceKey.exerciseViewChoices] = '{not json';
    expect((await read(container(), 7)).gender, ExerciseVideoGender.female);
  });
}
