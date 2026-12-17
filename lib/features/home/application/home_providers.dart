import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/progress_media/application/progress_media_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class HomeProviders {
  /// Whether a baseline progress check-in exists, for the first-run checklist.
  ///
  /// A one-shot read: the checklist only shows until the first workout, and
  /// Home refreshes it through [AppProviders.homeRefreshTriggerProvider].
  static final hasBaselineCheckInProvider = FutureProvider.autoDispose<bool>((
    ref,
  ) async {
    ref.watch(AppProviders.homeRefreshTriggerProvider);
    final repository = ref.watch(ProgressMediaProviders.repositoryProvider);
    return await repository.getBaselineSession() != null;
  }, retry: (_, _) => null);
}
