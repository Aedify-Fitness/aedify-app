import 'dart:io';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/network/network_status.dart';
import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/features/exercise_library/application/exercise_dataset_sync_state.dart';
import 'package:aedify/features/exercise_library/presentation/exercise_library_screen.dart';
import 'package:aedify/features/exercise_library/presentation/widgets/library_exercise_row.dart';
import 'package:aedify/features/exercise_library/presentation/exercise_detail_screen.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'bundled catalogue imports, browses and survives reopen without Firebase',
    (tester) async {
      final previousHttp = HttpOverrides.current;
      final blocked = _BlockedHttp();
      HttpOverrides.global = blocked;
      final root = await (await getTemporaryDirectory()).createTemp(
        'aedify_bundled_',
      );
      final file = File(p.join(root.path, 'fixture.sqlite'));
      var db = AppDatabase(NativeDatabase(file));
      ProviderContainer create() => ProviderContainer(
        overrides: [
          AppProviders.appDatabaseProvider.overrideWithValue(db),
          AppProviders.localFileStoreProvider.overrideWithValue(
            LocalFileStore(basePath: root.path),
          ),
          AppProviders.networkStatusProvider.overrideWithValue(_Offline()),
          AppProviders.firebaseAuthServiceProvider.overrideWith(
            (_) => throw StateError('Firebase auth must remain unused'),
          ),
          AppProviders.firebaseStorageClientProvider.overrideWith(
            (_) => throw StateError('Firebase storage must remain unused'),
          ),
        ],
      );
      var container = create();
      final router = GoRouter(
        initialLocation: AppRoutes.exercises().path,
        routes: [
          GoRoute(
            path: AppRoutes.exercises().path,
            name: AppRoutes.exercises().name,
            builder: (_, _) => const ExerciseLibraryScreen(),
          ),
          GoRoute(
            path: AppRoutes.exerciseDetail().path,
            name: AppRoutes.exerciseDetail().name,
            builder: (_, state) => ExerciseDetailScreen(
              exerciseId: int.parse(state.pathParameters['id']!),
            ),
          ),
        ],
      );
      try {
        await container
            .read(AppProviders.exerciseDatasetSyncControllerProvider.notifier)
            .initialize();
        final state = container
            .read(AppProviders.exerciseDatasetSyncControllerProvider)
            .requireValue;
        expect(
          state.phase,
          ExerciseDatasetSyncPhase.synced,
          reason: state.failure?.code,
        );
        expect(state.exerciseCount, 1902);
        expect(blocked.attempts, 0);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Barbell Curl');
        await tester.pumpAndSettle();
        final card = find.widgetWithText(LibraryExerciseRow, 'Barbell Curl');
        expect(card, findsOneWidget);
        expect(blocked.attempts, 0);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(find.byType(ExerciseDetailScreen), findsOneWidget);
        expect(
          (await container
                  .read(AppProviders.exerciseRepositoryProvider)
                  .getExerciseDetail(1))!
              .steps,
          isNotEmpty,
        );
        // Detail can render remote video posters from the supplied URLs. Those
        // requests stay blocked; importing and reopening must remain network-free.
        final posterAttempts = blocked.attempts;
        await container
            .read(AppProviders.exerciseRepositoryProvider)
            .setFavorite(exerciseId: 1, isFavorite: true);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        container.dispose();
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        container = create();
        await container
            .read(AppProviders.exerciseDatasetSyncControllerProvider.notifier)
            .initialize();
        expect(
          container
              .read(AppProviders.exerciseDatasetSyncControllerProvider)
              .requireValue
              .exerciseCount,
          1902,
        );
        expect(
          (await container
                  .read(AppProviders.exerciseRepositoryProvider)
                  .getExerciseDetail(1))!
              .isFavorite,
          isTrue,
        );
        expect(blocked.attempts, posterAttempts);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        container.dispose();
        await db.close();
        await root.delete(recursive: true);
        HttpOverrides.global = previousHttp;
      }
    },
  );
}

class _Offline implements NetworkStatus {
  @override
  bool get isOnline => false;
  @override
  Stream<bool> get onStatusChanged => const Stream.empty();
  @override
  Future<bool> check() =>
      throw StateError('Bundled import must not request connectivity');
  @override
  void dispose() {}
}

class _BlockedHttp extends HttpOverrides {
  int attempts = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw const SocketException('Offline acceptance');
  }
}
