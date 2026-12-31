import 'package:flutter/services.dart';

enum AppDataExportResult { saved, cancelled, tooLarge, failed }

abstract interface class AppDataExportDestination {
  Future<AppDataExportResult> save(Uint8List bytes);
}

/// Hands the JSON to the system file picker, on the exporter that the
/// analytics CSV also uses. The app keeps no copy.
class NativeAppDataExportDestination implements AppDataExportDestination {
  const NativeAppDataExportDestination();

  static const channel = MethodChannel('aedify/analytics_export');

  /// Matches the native limit.
  static const maxBytes = 32 * 1024 * 1024;

  @override
  Future<AppDataExportResult> save(Uint8List bytes) async {
    if (bytes.length > maxBytes) return AppDataExportResult.tooLarge;
    try {
      final saved = await channel.invokeMethod<bool>('saveJson', {
        'bytes': bytes,
      });
      return saved == true
          ? AppDataExportResult.saved
          : AppDataExportResult.cancelled;
    } catch (_) {
      return AppDataExportResult.failed;
    }
  }
}
