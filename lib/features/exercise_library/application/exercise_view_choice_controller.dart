import 'dart:convert';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/features/bodymap/application/bodymap_body_provider.dart';
import 'package:aedify/features/exercise_library/domain/exercise_view_choice.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The video and diagram choice for one exercise. It starts from the profile
/// and is remembered per exercise once changed.
class ExerciseViewChoiceController extends Notifier<ExerciseViewChoice> {
  ExerciseViewChoiceController(this.exerciseId);

  static final provider = NotifierProvider.autoDispose
      .family<ExerciseViewChoiceController, ExerciseViewChoice, int>(
        ExerciseViewChoiceController.new,
      );

  static final _logger = AppLogger(name: 'ExerciseViewChoiceController');

  /// Oldest choices are dropped first, so the preference stays small.
  static const _remembered = 200;

  final int exerciseId;
  ExerciseViewChoice? _saved;

  @override
  ExerciseViewChoice build() {
    final fallback = ExerciseViewChoice.forBody(
      ref.watch(BodymapBodyProvider.body),
    );
    if (_saved == null) _restore();
    return _saved ?? fallback;
  }

  Future<void> _restore() async {
    try {
      final saved = ExerciseViewChoice.decode((await _read())['$exerciseId']);
      if (saved == null || _saved != null || !ref.mounted) return;
      state = _saved = saved;
    } catch (error) {
      _logger.error('_restore — using the default', error: error);
    }
  }

  Future<void> choose(ExerciseViewChoice choice) async {
    if (choice == state) return;
    state = _saved = choice;
    try {
      final service = ref.read(AppProviders.preferencesServiceProvider);
      final all = await _read()
        ..remove('$exerciseId');
      all['$exerciseId'] = choice.encode();
      while (all.length > _remembered) {
        all.remove(all.keys.first);
      }
      await service.setString(
        PreferenceKey.exerciseViewChoices,
        jsonEncode(all),
      );
    } catch (error) {
      _logger.error('choose — not remembered', error: error);
    }
  }

  Future<Map<String, Object?>> _read() async {
    final text = await ref
        .read(AppProviders.preferencesServiceProvider)
        .getString(PreferenceKey.exerciseViewChoices);
    final value = text == null ? null : jsonDecode(text);
    return value is Map<String, Object?> ? value : {};
  }
}
