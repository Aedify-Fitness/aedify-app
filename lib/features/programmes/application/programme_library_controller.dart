import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/application/programme_library_state.dart';
import 'package:aedify/features/programmes/data/programme_repository.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/core/logging/app_logger.dart';

class ProgrammeLibraryController extends AsyncNotifier<ProgrammeLibraryState> {
  static final _logger = AppLogger(name: 'ProgrammeLibraryController');

  @override
  Future<ProgrammeLibraryState> build() async {
    _logger.info('build');
    return _load();
  }

  Future<ProgrammeLibraryState> _load() async {
    try {
      final useCase = ref.read(AppProviders.listProgrammesUseCaseProvider);
      final items = await useCase.execute();
      return ProgrammeLibraryState(items: items, isLoading: false);
    } catch (e) {
      _logger.error('_load — failure', error: e);
      return ProgrammeLibraryState(
        items: [],
        isLoading: false,
        errorCode: AppErrorCodes.loadFailed,
        errorMessage: AppStrings.programmesLoadFailed,
      );
    }
  }

  Future<void> reload() async {
    _logger.info('reload');
    state = const AsyncLoading();
    state = AsyncData(await _load());
  }

  /// Programmes changed in storage. Home, the Plan tab, calendars and
  /// programme workout pages each cache a programme, so all of them are
  /// refreshed along with this list; otherwise edits show only after a
  /// restart.
  Future<void> programmesChanged() async {
    ref.invalidate(AppProviders.programmeSyncProvider);
    ref.invalidate(AppProviders.programmeCalendarControllerProvider);
    ref.invalidate(AppProviders.workoutDetailControllerProvider);
    await reload();
  }

  Future<void> archiveProgramme(String id) async {
    _logger.info('archiveProgramme — id: $id');
    try {
      final repo = ref.read(AppProviders.programmeRepositoryProvider);
      await repo.archiveProgramme(id);
      await programmesChanged();
    } catch (e) {
      _logger.error('archiveProgramme — failure', error: e);
    }
  }

  Future<void> deleteProgramme(String id) async {
    _logger.info('deleteProgramme — id: $id');
    try {
      final repo = ref.read(AppProviders.programmeRepositoryProvider);
      await repo.deleteProgramme(id);
      await programmesChanged();
    } catch (e) {
      _logger.error('deleteProgramme — failure', error: e);
    }
  }

  Future<void> activateProgramme(String id) async {
    _logger.info('activateProgramme — id: $id');
    try {
      final repo = ref.read(AppProviders.programmeRepositoryProvider);
      await repo.activateProgramme(id);
      await programmesChanged();
    } catch (e) {
      _logger.error('activateProgramme — failure', error: e);
    }
  }

  /// Marks a programme completed. An active one stays on Home until its
  /// completion options are answered. Returns false when it failed.
  Future<bool> markCompleted(String id) =>
      _change('markCompleted', id, (repo) async {
        await repo.completeProgramme(id, keepOnHome: true);
      });

  /// Closes the completion options: the programme is completed and nothing
  /// is active.
  Future<bool> dismissCompletion(String id) =>
      _change('dismissCompletion', id, (repo) => repo.completeProgramme(id));

  /// Schedules the same programme again from next Monday and activates it.
  Future<bool> repeatProgramme(String id, {DateTime? now}) =>
      _change('repeatProgramme', id, (repo) async {
        final today = now ?? DateTime.now();
        await repo.repeatProgramme(
          id,
          startDate: DateTime(
            today.year,
            today.month,
            today.day + DateTime.daysPerWeek - today.weekday + 1,
          ),
        );
      });

  Future<bool> _change(
    String name,
    String id,
    Future<void> Function(ProgrammeRepository repo) action,
  ) async {
    _logger.info('$name — id: $id');
    try {
      await action(ref.read(AppProviders.programmeRepositoryProvider));
      await programmesChanged();
      return true;
    } catch (e) {
      _logger.error('$name — failure', error: e);
      return false;
    }
  }

  Future<void> deactivateProgramme(String id) async {
    _logger.info('deactivateProgramme — id: $id');
    try {
      final repo = ref.read(AppProviders.programmeRepositoryProvider);
      await repo.deactivateProgramme(id);
      await programmesChanged();
    } catch (e) {
      _logger.error('deactivateProgramme — failure', error: e);
    }
  }
}
