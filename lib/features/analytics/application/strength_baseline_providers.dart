import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/data/strength_baseline_repository.dart';
import 'package:aedify/features/analytics/domain/strength_baseline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class StrengthBaselineProviders {
  static final repository = Provider(
    (ref) =>
        StrengthBaselineRepository(ref.watch(AppProviders.appDatabaseProvider)),
  );

  static final baselines = StreamProvider.autoDispose<List<StrengthBaseline>>(
    (ref) => ref.watch(repository).watch(),
    retry: (_, _) => null,
  );
}
