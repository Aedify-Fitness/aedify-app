import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/encryption/database_unreadable.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/core/storage/secure_storage_service.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';

enum StartupPhase { initializing, success, failure }

class BootstrapFailure {
  final String code;
  final String message;
  final bool retryable;

  /// The database can't be unlocked, so the user may have to start over.
  bool get databaseUnreadable => code == AppErrorCodes.databaseUnreadable;

  /// A database that failed to open keeps failing until it is created anew.
  bool get retryNeedsRestart =>
      databaseUnreadable || code == AppErrorCodes.databaseOpenFailed;

  const BootstrapFailure({
    required this.code,
    required this.message,
    this.retryable = true,
  });
}

class BootstrapState {
  final StartupPhase phase;
  final BootstrapFailure? failure;
  final bool isOffline;

  const BootstrapState({
    required this.phase,
    this.failure,
    this.isOffline = false,
  });

  const BootstrapState.initializing() : this(phase: StartupPhase.initializing);

  const BootstrapState.success({bool isOffline = false})
    : this(phase: StartupPhase.success, isOffline: isOffline);

  const BootstrapState.failure(BootstrapFailure failure)
    : this(phase: StartupPhase.failure, failure: failure);
}

class BootstrapController extends Notifier<BootstrapState> {
  static final _logger = AppLogger(name: 'BootstrapController');

  @override
  BootstrapState build() {
    _logger.info(
      'build — phase transition',
      metadata: {'phase': 'initializing'},
    );
    return const BootstrapState.initializing();
  }

  Future<void> start() async {
    state = const BootstrapState.initializing();
    try {
      await ref.read(AppProviders.firebaseBootstrapProvider).initialize();
      await _openDatabase();
      await ref
          .read(AppProviders.localFileStoreProvider)
          .ensureCoreDirectories();
      await ref
          .read(AppProviders.localFileStoreProvider)
          .cleanupProgressPhotoDrafts();

      bool offline = false;
      try {
        offline = !(await ref.read(AppProviders.networkStatusProvider).check());
      } catch (_) {
        offline = true;
      }

      await ref
          .read(AppProviders.exerciseDatasetSyncControllerProvider.notifier)
          .initialize();

      state = BootstrapState.success(isOffline: offline);
    } on BootstrapFailure catch (f) {
      state = BootstrapState.failure(f);
    } catch (e, s) {
      _logger.error('build failed', error: e, stackTrace: s);
      state = BootstrapState.failure(
        BootstrapFailure(
          code: AppErrorCodes.startupError,
          message: AppErrorStrings.unexpectedStatusMessage,
          retryable: true,
        ),
      );
    }
  }

  Future<void> retry() => start();

  Future<void> _openDatabase() async {
    try {
      await ref.read(AppProviders.appDatabaseProvider).readiness();
    } catch (error) {
      _logger.error('database did not open', error: error);
      // Secure storage can refuse for good too, so it gets the same way out.
      if (error is DatabaseUnreadable || error is SecureStorageFailure) {
        throw const BootstrapFailure(
          code: AppErrorCodes.databaseUnreadable,
          message: AppErrorStrings.databaseUnreadableMessage,
        );
      }
      throw const BootstrapFailure(
        code: AppErrorCodes.databaseOpenFailed,
        message: AppErrorStrings.unexpectedStatusMessage,
      );
    }
  }
}
