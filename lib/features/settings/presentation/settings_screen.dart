import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/application/exercise_dataset_sync_state.dart';
import 'package:aedify/features/progress_media/presentation/progress_reminder_screen.dart';
import 'package:aedify/features/settings/application/settings_controller.dart';
import 'package:aedify/features/settings/application/settings_summary_providers.dart';
import 'package:aedify/features/settings/domain/settings_edit_draft.dart';
import 'package:aedify/features/settings/presentation/widgets/data_rows.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/theme_mode_setting.dart';
import 'package:aedify/shared/theme/app_colors.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Settings v2: appearance cards and grouped rows that save on tap.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(AppProviders.settingsControllerProvider);
    void reload() =>
        ref.read(AppProviders.settingsControllerProvider.notifier).reload();

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: settingsAsync.when(
          loading: () =>
              const _Shell(child: Center(child: CircularProgressIndicator())),
          error: (_, _) => _Shell(
            child: _ErrorView(
              message: AppErrorStrings.settingsLoadFailedMessage,
              onRetry: reload,
            ),
          ),
          data: (state) {
            if (state.hasError && state.viewData == null) {
              return _Shell(
                child: _ErrorView(
                  message:
                      state.errorMessage ??
                      AppErrorStrings.settingsLoadFailedMessage,
                  onRetry: reload,
                ),
              );
            }
            return _SettingsContent(state: state);
          },
        ),
      ),
    );
  }
}

/// Header above a non-scrolling body (loading and error states).
class _Shell extends StatelessWidget {
  const _Shell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppAccountTokens.pagePadding,
      vertical: AppAccountTokens.pageTop,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppPageHeader(title: AppStrings.settings),
        Expanded(child: child),
      ],
    ),
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              OutlinedSvgAssets.exclamationCircle,
              width: AppSpacing.xxl,
              height: AppSpacing.xxl,
              colorFilter: ColorFilter.mode(
                context.colorScheme.error,
                BlendMode.srcIn,
              ),
            ),
            AppWhiteSpace.hMd,
            Text(
              message,
              style: AppTextStyles.bodyMd.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            AppWhiteSpace.hLg,
            FilledButton(
              onPressed: onRetry,
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsContent extends ConsumerWidget {
  const _SettingsContent({required this.state});

  final SettingsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(
      AppProviders.settingsControllerProvider.notifier,
    );
    final draft = state.editDraft ?? const SettingsEditDraft();
    final view = state.viewData;
    final progressOn = view?.progressMediaEnabled == true;
    void apply(SettingsEditDraft next) => controller.apply(next);

    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppAccountTokens.pagePadding,
        vertical: AppAccountTokens.pageTop,
      ),
      children: [
        const AppPageHeader(title: AppStrings.settings),
        if (state.errorMessage != null) ...[
          AppWhiteSpace.hMd,
          _ErrorBanner(message: state.errorMessage!),
        ],
        AppWhiteSpace.hMd,
        _AppearanceCard(
          selected: draft.themeMode,
          onSelected: (mode) => apply(draft.copyWith(themeMode: mode)),
        ),
        AppWhiteSpace.hMd,
        AppGroupCard(
          title: AppStrings.appSettings,
          children: [
            AppGroupRow(
              key: const ValueKey('settings-units-row'),
              label: AppStrings.preferredUnits,
              value: draft.preferredUnits.displayLabel,
              chevron: false,
              onTap: () => apply(
                draft.copyWith(
                  preferredUnits: _next(
                    PreferredUnit.values,
                    draft.preferredUnits,
                  ),
                ),
              ),
            ),
            _ToggleRow(
              rowKey: const ValueKey('settings-notifications-toggle'),
              label: AppStrings.notifications,
              value: draft.notificationsEnabled,
              onChanged: (on) =>
                  apply(draft.copyWith(notificationsEnabled: on)),
            ),
            const TrainingRemindersRow(),
            if (progressOn) const _RemindersRow(),
            _ToggleRow(
              rowKey: const ValueKey('settings-exercise-audio-toggle'),
              label: AppStrings.exerciseAudio,
              value: draft.exerciseAudioEnabled,
              onChanged: (on) =>
                  apply(draft.copyWith(exerciseAudioEnabled: on)),
            ),
            _ToggleRow(
              rowKey: const ValueKey('settings-timer-sound-toggle'),
              label: AppStrings.workoutTimerSound,
              value: draft.workoutTimerSoundEnabled,
              onChanged: (on) =>
                  apply(draft.copyWith(workoutTimerSoundEnabled: on)),
            ),
          ],
        ),
        AppWhiteSpace.hMd,
        const AppGroupCard(
          title: AppStrings.aiTabTitle,
          children: [_KeyRow(), ReferenceFilesRow()],
        ),
        AppWhiteSpace.hMd,
        AppGroupCard(
          title: AppStrings.privacyAndStorage,
          children: [
            if (progressOn) const _ProgressStorageRow(),
            _ToggleRow(
              rowKey: const ValueKey('settings-diagnostics-toggle'),
              label: AppStrings.crashDiagnostics,
              value: draft.crashlyticsEnabled,
              plain: true,
              onChanged: (on) => apply(draft.copyWith(crashlyticsEnabled: on)),
            ),
            _ToggleRow(
              rowKey: const ValueKey('settings-redaction-toggle'),
              label: AppStrings.strictRedaction,
              value: draft.redactionStrictMode,
              onChanged: (on) => apply(draft.copyWith(redactionStrictMode: on)),
            ),
            if (view?.diagnosticsEnabled == true)
              AppGroupRow(
                key: const ValueKey('settings-diagnostics-row'),
                label: AppStrings.diagnostics,
                onTap: () => context.pushNamed(AppRoutes.diagnostics().name),
              ),
          ],
        ),
        AppWhiteSpace.hMd,
        const AppGroupCard(
          title: AppStrings.settingsData,
          children: [
            _LibraryRow(),
            _RefreshLibraryRow(),
            ExportDataRow(),
            DeleteDataRow(),
          ],
        ),
        AppWhiteSpace.hMd,
        Text(
          AppStrings.settingsFooter,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySm.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        AppWhiteSpace.hLg,
      ],
    );
  }

  static T _next<T>(List<T> values, T current) =>
      values[(values.indexOf(current) + 1) % values.length];
}

/// On/off row: the whole row toggles, and is announced as a switch.
class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.rowKey,
    required this.label,
    required this.value,
    required this.onChanged,
    this.plain = false,
  });

  final Key rowKey;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// Shows the value as plain text rather than an iris badge when on.
  final bool plain;

  @override
  Widget build(BuildContext context) => AppGroupRow(
    key: rowKey,
    label: label,
    value: value ? AppStrings.settingOn : AppStrings.settingOff,
    tone: value && !plain ? AppRowValueTone.on : AppRowValueTone.plain,
    chevron: false,
    toggled: value,
    onTap: () => onChanged(!value),
  );
}

class _RemindersRow extends ConsumerWidget {
  const _RemindersRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cadence = ref
        .watch(SettingsSummaryProviders.reminderCadenceProvider)
        .asData
        ?.value;
    return AppGroupRow(
      key: const ValueKey('settings-reminders-row'),
      label: AppStrings.progressReminderTitle,
      value: cadence == null ? null : ProgressReminderLabels.cadence(cadence),
      chevron: false,
      onTap: () async {
        await context.pushNamed(AppRoutes.progressReminders().name);
        ref.invalidate(SettingsSummaryProviders.reminderCadenceProvider);
      },
    );
  }
}

class _KeyRow extends ConsumerWidget {
  const _KeyRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = ref.watch(SettingsSummaryProviders.activeKeyLabelProvider);
    return AppGroupRow(
      key: const ValueKey('settings-byok-row'),
      label: AppStrings.byokSetup,
      subtitle: AppStrings.secureStorageNotice,
      value: label.isLoading
          ? null
          : label.asData?.value ?? AppStrings.programmeTargetsNotSet,
      chevron: false,
      onTap: () async {
        await context.pushNamed(AppRoutes.byokSettings().name);
        ref.invalidate(SettingsSummaryProviders.activeKeyLabelProvider);
      },
    );
  }
}

class _ProgressStorageRow extends ConsumerWidget {
  const _ProgressStorageRow();

  /// Whole MiB from 10 MiB up; one decimal below that.
  static String _mib(int bytes) {
    final mib = bytes / (1024 * 1024);
    return mib.toStringAsFixed(mib >= 10 ? 0 : 1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref
        .watch(SettingsSummaryProviders.progressBytesProvider)
        .asData
        ?.value;
    return AppGroupRow(
      key: const ValueKey('settings-progress-storage'),
      label: AppStrings.progressMedia,
      value: bytes == null ? null : AppStrings.progressSizeMiB(_mib(bytes)),
      chevron: false,
      onTap: () async {
        await context.pushNamed(AppRoutes.progressStorage().name);
        ref.invalidate(SettingsSummaryProviders.progressBytesProvider);
      },
    );
  }
}

/// Exercise library row: exercise count and sync status.
class _LibraryRow extends ConsumerWidget {
  const _LibraryRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(AppProviders.exerciseDatasetSyncControllerProvider);
    final count = sync.asData?.value.exerciseCount;
    final (status, synced) = sync.when(
      loading: () => (AppStrings.exerciseLibrarySyncing, false),
      error: (_, _) => (AppStrings.exerciseLibrarySyncFailedLabel, false),
      data: (state) {
        if (state.isSynced) return (AppStrings.exerciseLibrarySynced, true);
        if (state.needsInitialSync) {
          return (AppStrings.exerciseLibraryNeverSynced, false);
        }
        if (state.hasFailure) {
          return (AppStrings.exerciseLibrarySyncFailedLabel, false);
        }
        return (AppStrings.exerciseLibrarySyncing, false);
      },
    );
    return AppGroupRow(
      key: const ValueKey('settings-library-row'),
      label: AppStrings.exerciseLibrary,
      subtitle: count == null ? null : AppStrings.exerciseLibraryResults(count),
      value: status,
      badge: true,
      tone: synced ? AppRowValueTone.on : AppRowValueTone.plain,
    );
  }
}

/// "Refresh exercise library": downloads the dataset again, with its progress.
class _RefreshLibraryRow extends ConsumerWidget {
  const _RefreshLibraryRow();

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(AppProviders.exerciseDatasetSyncControllerProvider.notifier)
        .refresh();
    if (!messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          ExerciseDatasetUpdateResult.updated ||
          ExerciseDatasetUpdateResult.upToDate =>
            AppStrings.exerciseLibraryRefreshed,
          ExerciseDatasetUpdateResult.offline =>
            AppStrings.exerciseLibraryRefreshOffline,
          ExerciseDatasetUpdateResult.appUpdateRequired =>
            AppStrings.exerciseLibraryAppUpdate,
          ExerciseDatasetUpdateResult.failed =>
            AppStrings.exerciseLibraryRefreshFailed,
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(AppProviders.exerciseDatasetSyncControllerProvider);
    final state = sync.asData?.value;
    final busy = sync.isLoading || (state?.isLoading ?? false);
    final percent = state?.downloadPercent;
    return AppGroupRow(
      key: const ValueKey('settings-refresh-library'),
      label: AppStrings.refreshExerciseLibrary,
      subtitle: percent == null
          ? AppStrings.refreshExerciseLibraryHint
          : AppStrings.loadingExerciseLibrary(percent),
      chevron: false,
      onTap: busy ? null : () => _refresh(context, ref),
    );
  }
}

/// "Appearance": System / Light / Dark cards with a colour swatch each.
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.selected, required this.onSelected});

  final ThemeModeSetting selected;
  final ValueChanged<ThemeModeSetting> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppAccountTokens.appearancePadding),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: context.semanticColors.line),
        borderRadius: BorderRadius.circular(AppAccountTokens.groupRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              AppStrings.appearance,
              style: AppTextStyles.labelMd.copyWith(color: scheme.onSurface),
            ),
          ),
          const SizedBox(height: AppAccountTokens.appearanceGap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, mode) in ThemeModeSetting.values.indexed) ...[
                if (i > 0)
                  const SizedBox(width: AppAccountTokens.appearanceOptionGap),
                Expanded(
                  child: _AppearanceOption(
                    mode: mode,
                    selected: mode == selected,
                    onTap: () => onSelected(mode),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  const _AppearanceOption({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final ThemeModeSetting mode;
  final bool selected;
  final VoidCallback onTap;

  /// The swatch shows the page colour of the theme it picks, so it uses the
  /// raw palette rather than the current theme.
  Decoration _swatch(Color line) {
    const radius = BorderRadius.all(
      Radius.circular(AppAccountTokens.appearanceSwatchRadius),
    );
    final border = Border.all(color: line);
    return switch (mode) {
      ThemeModeSetting.light => BoxDecoration(
        color: AedifyPaletteLight.background,
        border: border,
        borderRadius: radius,
      ),
      ThemeModeSetting.dark => BoxDecoration(
        color: AedifyPaletteDark.background,
        border: border,
        borderRadius: radius,
      ),
      ThemeModeSetting.system => BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AedifyPaletteLight.background,
            AedifyPaletteLight.background,
            AedifyPaletteDark.background,
            AedifyPaletteDark.background,
          ],
          stops: [0, 0.5, 0.5, 1],
        ),
        border: border,
        borderRadius: radius,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    const radius = BorderRadius.all(
      Radius.circular(AppAccountTokens.appearanceOptionRadius),
    );
    return Semantics(
      key: ValueKey('settings-theme-${mode.name}'),
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      checked: selected,
      label: mode.displayLabel,
      excludeSemantics: true,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(
                  color: semantic.blueText,
                  width: AppAccountTokens.appearanceSelectedBorder,
                )
              : BorderSide(color: semantic.line),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const RoundedRectangleBorder(borderRadius: radius),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppAccountTokens.appearanceOptionHorizontal,
              vertical: AppAccountTokens.appearanceOptionVertical,
            ),
            child: Column(
              children: [
                Container(
                  height: AppAccountTokens.appearanceSwatchHeight,
                  decoration: _swatch(semantic.line),
                ),
                AppWhiteSpace.hSm,
                Text(
                  mode.displayLabel,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              OutlinedSvgAssets.exclamationCircle,
              width: AppSizing.iconMd,
              height: AppSizing.iconMd,
              colorFilter: ColorFilter.mode(
                context.colorScheme.onErrorContainer,
                BlendMode.srcIn,
              ),
            ),
            AppWhiteSpace.wSm,
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.labelMd.copyWith(
                  color: context.colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
