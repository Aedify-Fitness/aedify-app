import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/components/app_radio_card.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_strings.dart';
import 'package:aedify/features/progress_media/application/progress_reminder_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/domain/progress_reminder.dart';
import 'package:aedify/features/progress_media/presentation/progress_gallery_components.dart';
import 'package:aedify/features/progress_media/presentation/progress_photo_components.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

abstract final class ProgressReminderLabels {
  static String cadence(ProgressReminderCadence cadence) => switch (cadence) {
    ProgressReminderCadence.twoWeeks => AppStrings.progressReminderTwoWeeks,
    ProgressReminderCadence.monthly => AppStrings.progressReminderMonthly,
    ProgressReminderCadence.threeMonths =>
      AppStrings.progressReminderThreeMonths,
    ProgressReminderCadence.off => AppStrings.settingOff,
  };
  static String status(ProgressReminderView view) => switch (view.status) {
    ProgressReminderStatus.noSession => AppStrings.progressReminderNoSession,
    ProgressReminderStatus.off => AppStrings.progressReminderOff,
    ProgressReminderStatus.appDisabled =>
      AppStrings.progressReminderAppDisabled,
    ProgressReminderStatus.permissionDenied =>
      AppStrings.progressReminderPermission,
    ProgressReminderStatus.unsupported =>
      AppStrings.progressReminderUnsupported,
    ProgressReminderStatus.failed =>
      view.failure?.message ?? AppErrorStrings.progressReminderPlatform,
    ProgressReminderStatus.scheduled => AppStrings.progressReminderNext(
      DateFormat.yMMMd().add_jm().format(
        view.context.reminder.nextReminderAt!.toLocal(),
      ),
    ),
  };
}

class ProgressReminderScreen extends StatelessWidget {
  const ProgressReminderScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
            child: AppPageHeader(title: AppStrings.progressReminderTitle),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                left: AppSpacing.marginMobile,
                right: AppSpacing.marginMobile,
                top: AppCaptureTokens.gap,
                bottom: AppSpacing.lg,
              ),
              child: const ProgressReminderPanel(page: true),
            ),
          ),
        ],
      ),
    ),
  );
}

class ProgressReminderSummary extends ConsumerWidget {
  const ProgressReminderSummary({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref
        .watch(ProgressReminderProviders.controllerProvider)
        .asData
        ?.value;
    if (view?.context.reminder.canPrompt == true) {
      return const ProgressReminderPanel();
    }
    return TextButton(
      key: const ValueKey('progress_reminders'),
      onPressed: () => context.pushNamed(AppRoutes.progressReminders().name),
      child: const Text(AppStrings.progressReminderTitle),
    );
  }
}

/// Rhythm, time of day and the next reminder, applied together.
///
/// On the reminders page ([page]) the page header carries the title, so
/// the panel shows a heading only when it asks after a first check-in.
class ProgressReminderPanel extends ConsumerStatefulWidget {
  const ProgressReminderPanel({super.key, this.page = false});

  final bool page;

  @override
  ConsumerState<ProgressReminderPanel> createState() =>
      _ProgressReminderPanelState();
}

class _ProgressReminderPanelState extends ConsumerState<ProgressReminderPanel> {
  ProgressReminderCadence? _selected;
  int? _minutes;

  String _time(BuildContext context, int minutes) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );

  Future<void> _pickTime(int minutes) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked != null && mounted) {
      setState(() => _minutes = picked.hour * 60 + picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = ProgressReminderProviders.controllerProvider;
    return ref
        .watch(provider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: LinearProgressIndicator(),
          ),
          error: (_, _) => ProgressGalleryMessage(
            message: AppErrorStrings.progressReminderStorage,
            retry: () => ref.read(provider.notifier).refresh(),
          ),
          data: (view) {
            final body = _body(view, ref.read(provider.notifier));
            return widget.page ? body : ProgressPhotoPanel(child: body);
          },
        );
  }

  Widget _body(
    ProgressReminderView view,
    ProgressReminderController controller,
  ) {
    final cs = context.colorScheme;
    final current = view.context.reminder;
    final selected =
        _selected ?? current.cadence ?? ProgressReminderCadence.monthly;
    final minutes = _minutes ?? current.minutes;
    final next = ProgressReminderPolicy.preview(
      current.lastSessionAt,
      selected,
      minutes,
      DateTime.now(),
    );
    final muted = AppTextStyles.bodyMd.copyWith(color: cs.onSurfaceVariant);
    final warning =
        view.status != ProgressReminderStatus.scheduled &&
        !(view.status == ProgressReminderStatus.off &&
            view.context.hasSessions);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.page || current.canPrompt) ...[
          ProgressGalleryHeading(
            current.canPrompt
                ? AppStrings.progressReminderPrompt
                : AppStrings.progressReminderTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(ProgressReminderStrings.hint, style: muted),
        if (warning) ...[
          const SizedBox(height: AppCaptureTokens.gap),
          Semantics(
            liveRegion: true,
            child: Text(
              ProgressReminderLabels.status(view),
              key: const ValueKey('reminder_status'),
              style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
            ),
          ),
        ],
        if (view.context.hasSessions) ...[
          const SizedBox(height: AppCaptureTokens.gap),
          for (final cadence in ProgressReminderCadence.values)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppRadioCard(
                key: ValueKey('reminder_${cadence.name}'),
                label: ProgressReminderLabels.cadence(cadence),
                subtitle: cadence == ProgressReminderCadence.monthly
                    ? ProgressReminderStrings.recommended
                    : null,
                selected: selected == cadence,
                onTap: view.busy
                    ? null
                    : () => setState(() => _selected = cadence),
              ),
            ),
          if (selected != ProgressReminderCadence.off) ...[
            const SizedBox(height: AppSpacing.sm),
            _TimeRow(
              time: _time(context, minutes),
              onTap: view.busy ? null : () => _pickTime(minutes),
            ),
            if (next != null) ...[
              const SizedBox(height: AppCaptureTokens.gap),
              Semantics(
                liveRegion: true,
                child: Text(
                  ProgressReminderStrings.next(
                    DateFormat('EEE d MMM').format(next),
                    _time(context, next.hour * 60 + next.minute),
                  ),
                  key: const ValueKey('reminder_next'),
                  style: muted,
                ),
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const ValueKey('reminder_apply'),
            style: AppPillButtons.primary(context).copyWith(
              minimumSize: const WidgetStatePropertyAll(
                Size.fromHeight(AppCaptureTokens.saveHeight),
              ),
            ),
            onPressed: view.busy
                ? null
                : () => controller.choose(
                    selected,
                    minutes: selected == ProgressReminderCadence.off
                        ? null
                        : minutes,
                  ),
            child: Text(
              view.busy
                  ? AppStrings.progressPhotoWorking
                  : selected == ProgressReminderCadence.off ||
                        view.status == ProgressReminderStatus.scheduled
                  ? AppStrings.progressReminderApply
                  : AppStrings.progressReminderEnable,
              textAlign: TextAlign.center,
            ),
          ),
          if (view.status == ProgressReminderStatus.failed ||
              view.status == ProgressReminderStatus.permissionDenied)
            TextButton(
              onPressed: view.busy ? null : controller.refresh,
              child: const Text(AppStrings.retry),
            ),
        ],
      ],
    );
  }
}

/// "Time — Morning light is most consistent — 08:00"; opens a time picker.
class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.time, required this.onTap});

  final String time;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Material(
      key: const ValueKey('reminder_time'),
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadioCardTokens.radius),
        side: BorderSide(color: context.semanticColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppRadioCardTokens.padding),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ProgressReminderStrings.time,
                    style: AppTextStyles.labelMd.copyWith(
                      fontSize: AppFontSizes.body,
                      color: cs.onSurface,
                    ),
                  ),
                  Text(
                    ProgressReminderStrings.timeHint,
                    style: AppTextStyles.bodySm.copyWith(
                      fontSize: AppFontSizes.sm,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Text(
                time,
                style: AppTextStyles.labelMd.copyWith(
                  fontSize: AppFontSizes.body,
                  color: context.semanticColors.blueText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
