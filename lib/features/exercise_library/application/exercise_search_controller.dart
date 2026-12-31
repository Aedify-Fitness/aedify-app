import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExerciseSearchState {
  const ExerciseSearchState({
    required this.filters,
    required this.items,
    required this.isLoading,
    this.errorCode,
    this.errorMessage,
  });

  final ExerciseFilterState filters;
  final List<ExerciseListItem> items;
  final bool isLoading;
  final String? errorCode;
  final String? errorMessage;

  bool get isEmpty => items.isEmpty && !isLoading;

  ExerciseSearchState copyWith({
    ExerciseFilterState? filters,
    List<ExerciseListItem>? items,
    bool? isLoading,
    String? errorCode,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExerciseSearchState(
      filters: filters ?? this.filters,
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class ExerciseSearchController extends Notifier<ExerciseSearchState> {
  static final _logger = AppLogger(name: 'ExerciseSearchController');

  @override
  ExerciseSearchState build() {
    // A newer dataset can arrive while the list is open.
    ref.listen(
      AppProviders.exerciseDatasetSyncControllerProvider.select(
        (sync) => switch (sync.asData?.value) {
          final value? when value.isSynced => value.libraryVersion,
          _ => null,
        },
      ),
      (previous, next) {
        if (next != null && next != previous) reload();
      },
    );
    _loadInitial();
    return const ExerciseSearchState(
      filters: ExerciseFilterState(),
      items: [],
      isLoading: true,
    );
  }

  Future<void> _loadInitial() async {
    try {
      final repository = ref.read(AppProviders.exerciseRepositoryProvider);
      final filters = const ExerciseFilterState();
      final items = await repository.searchExercises(filters);
      if (!ref.mounted) return;
      state = ExerciseSearchState(
        filters: filters,
        items: items,
        isLoading: false,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = ExerciseSearchState(
        filters: const ExerciseFilterState(),
        items: [],
        isLoading: false,
        errorCode: AppErrorCodes.loadFailed,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> updateSearchQuery(String query) async {
    _logger.debug('updateSearchQuery — query: $query');
    final updatedFilters = state.filters.copyWith(searchQuery: query);
    await _reloadWithFilters(updatedFilters);
  }

  Future<void> updateFilters(ExerciseFilterState filters) async {
    await _reloadWithFilters(filters);
  }

  Future<void> clearFilters() async {
    await _reloadWithFilters(const ExerciseFilterState());
  }

  /// Drops the quick chip and every Filters-sheet choice but keeps the
  /// search text, for "Clear filters" under a search with no results.
  Future<void> clearFiltersKeepingSearch() async {
    await _reloadWithFilters(state.filters.withoutFilters());
  }

  /// How many exercises [filters] would show, without changing the list.
  Future<int> count(ExerciseFilterState filters) async {
    final items = await ref
        .read(AppProviders.exerciseRepositoryProvider)
        .searchExercises(filters);
    return items.length;
  }

  Future<void> reload() async {
    _logger.debug('reload');
    await _reloadWithFilters(state.filters);
  }

  /// Saves a favourite change and updates the visible row at once; the row
  /// reverts if the save fails.
  Future<void> setFavorite(int exerciseId, bool isFavorite) async {
    List<ExerciseListItem> withFavorite(bool value) => [
      for (final item in state.items)
        item.id == exerciseId ? item.copyWith(isFavorite: value) : item,
    ];
    state = state.copyWith(items: withFavorite(isFavorite));
    try {
      await ref
          .read(AppProviders.exerciseRepositoryProvider)
          .setFavorite(exerciseId: exerciseId, isFavorite: isFavorite);
      if (state.filters.favoritesOnly && !isFavorite) await reload();
    } catch (e) {
      _logger.error('setFavorite failed', error: e);
      state = state.copyWith(items: withFavorite(!isFavorite));
    }
  }

  /// Bumped per search so a slower, older answer never replaces a newer one.
  int _request = 0;

  Future<void> _reloadWithFilters(ExerciseFilterState filters) async {
    final request = ++_request;
    state = state.copyWith(filters: filters, isLoading: true, clearError: true);

    try {
      final repository = ref.read(AppProviders.exerciseRepositoryProvider);
      final items = await repository.searchExercises(filters);
      if (!ref.mounted || request != _request) return;
      state = ExerciseSearchState(
        filters: filters,
        items: items,
        isLoading: false,
      );
    } catch (e) {
      _logger.error('reload failed', error: e);
      if (!ref.mounted || request != _request) return;
      state = ExerciseSearchState(
        filters: filters,
        items: state.items,
        isLoading: false,
        errorCode: AppErrorCodes.searchFailed,
        errorMessage: e.toString(),
      );
    }
  }
}
