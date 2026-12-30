import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/progress_media/application/progress_media_providers.dart';
import 'package:aedify/features/progress_media/application/progress_reminder_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/settings/domain/byok_config_view_data.dart';
import 'package:aedify/features/settings/domain/byok_model_option.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Read-only values shown on the Settings rows. Each one resolves to `null`
/// when it cannot be read, so a failing source never blocks the page.
abstract final class SettingsSummaryProviders {
  /// Name of the active AI key's provider, or `null` when no key is set.
  static final activeKeyLabelProvider = FutureProvider.autoDispose<String?>((
    ref,
  ) async {
    try {
      final config = await ref
          .read(AppProviders.byokRepositoryProvider)
          .getActiveConfig();
      if (config == null || !config.hasKey) return null;
      final name = config.displayName?.trim() ?? '';
      return name.isNotEmpty ? name : providerLabel(config.providerName);
    } catch (_) {
      return null;
    }
  });

  /// Saved check-in reminder cadence; `off` when reminders are off.
  static final reminderCadenceProvider =
      FutureProvider.autoDispose<ProgressReminderCadence?>((ref) async {
        try {
          final context = await ref
              .read(ProgressReminderProviders.repositoryProvider)
              .load();
          final reminder = context.reminder;
          if (!reminder.enabled) return ProgressReminderCadence.off;
          return reminder.cadence ?? ProgressReminderCadence.off;
        } catch (_) {
          return null;
        }
      });

  /// Bytes used by saved progress media on this device.
  static final progressBytesProvider = FutureProvider.autoDispose<int?>((
    ref,
  ) async {
    try {
      final usage = await ref
          .read(ProgressMediaProviders.repositoryProvider)
          .getStorageUsage();
      return usage.totalBytes;
    } catch (_) {
      return null;
    }
  });

  /// The catalogue entry and saved config for one provider + model, used by
  /// the capabilities page for the cost and key status.
  static final modelSummaryProvider = FutureProvider.autoDispose
      .family<
        ({ByokModelOption? option, ByokConfigViewData? config}),
        ({AiProviderName provider, String model})
      >((ref, key) async {
        final repository = ref.read(AppProviders.byokRepositoryProvider);
        ByokModelOption? option;
        ByokConfigViewData? config;
        try {
          final providers = await repository.getProviderOptions();
          option = providers
              .where((p) => p.providerName == key.provider)
              .expand((p) => p.models)
              .where((m) => m.id == key.model)
              .firstOrNull;
        } catch (_) {}
        try {
          final configs = await repository.getConfigs();
          final matches = configs.where(
            (c) =>
                c.providerName == key.provider && c.selectedModel == key.model,
          );
          config =
              matches.where((c) => c.isActive).firstOrNull ??
              matches.firstOrNull;
        } catch (_) {}
        return (option: option, config: config);
      });

  static String providerLabel(AiProviderName provider) => switch (provider) {
    AiProviderName.openai => AppStrings.byokProviderNameOpenAi,
    AiProviderName.anthropic => AppStrings.byokProviderNameAnthropic,
    AiProviderName.google => AppStrings.byokProviderNameGoogle,
    AiProviderName.otherSupported => AppStrings.byokProviderNameOther,
  };
}
