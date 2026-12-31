import 'package:aedify/features/notifications/application/training_reminder_controller.dart';
import 'package:aedify/features/notifications/domain/training_reminder.dart';
import 'package:aedify/features/notifications/notification_strings.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Settings → Training reminders: one switch per reminder, and the time.
class TrainingRemindersScreen extends ConsumerWidget {
  const TrainingRemindersScreen({super.key});

  Future<void> _guard(BuildContext context, Future<void> change) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await change;
    } catch (_) {
      if (!messenger.mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text(NotificationStrings.failed)),
      );
    }
  }

  Future<void> _pickTime(
    BuildContext context,
    TrainingReminderController controller,
    int minutes,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked == null || !context.mounted) return;
    await _guard(
      context,
      controller.setMinutes(picked.hour * 60 + picked.minute),
    );
  }

  static String? _notice(TrainingReminderStatus status) => switch (status) {
    TrainingReminderStatus.appDisabled => NotificationStrings.appDisabled,
    TrainingReminderStatus.permissionDenied =>
      NotificationStrings.permissionDenied,
    TrainingReminderStatus.failed => NotificationStrings.failed,
    TrainingReminderStatus.off || TrainingReminderStatus.ready => null,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = TrainingReminderProviders.controller;
    final state = ref.watch(provider);
    final view = state.asData?.value;
    final controller = ref.read(provider.notifier);
    final cs = context.colorScheme;
    final notice = state.hasError
        ? NotificationStrings.failed
        : view == null
        ? null
        : _notice(view.status);
    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppAccountTokens.pagePadding,
            vertical: AppAccountTokens.pageTop,
          ),
          children: [
            const AppPageHeader(title: NotificationStrings.title),
            AppWhiteSpace.hMd,
            Text(
              NotificationStrings.intro,
              style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
            ),
            if (notice != null) ...[
              AppWhiteSpace.hMd,
              Semantics(
                liveRegion: true,
                child: Text(
                  notice,
                  key: const ValueKey('training_reminders_notice'),
                  style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => _guard(context, controller.refresh()),
                  child: const Text(AppStrings.retry),
                ),
              ),
            ],
            AppWhiteSpace.hMd,
            if (view != null)
              AppGroupCard(
                children: [
                  for (final type in TrainingReminderType.values) ...[
                    _TypeRow(
                      type: type,
                      on: view.settings.enabled.contains(type),
                      onChanged: (on) =>
                          _guard(context, controller.setEnabled(type, on: on)),
                    ),
                    if (type == TrainingReminderType.workout &&
                        view.settings.enabled.contains(type))
                      AppGroupRow(
                        key: const ValueKey('training_reminder_time'),
                        label: NotificationStrings.time,
                        value: MaterialLocalizations.of(context)
                            .formatTimeOfDay(
                              TimeOfDay(
                                hour: view.settings.minutes ~/ 60,
                                minute: view.settings.minutes % 60,
                              ),
                              alwaysUse24HourFormat:
                                  MediaQuery.alwaysUse24HourFormatOf(context),
                            ),
                        chevron: false,
                        onTap: () => _pickTime(
                          context,
                          controller,
                          view.settings.minutes,
                        ),
                      ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.type,
    required this.on,
    required this.onChanged,
  });

  final TrainingReminderType type;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => AppGroupRow(
    key: ValueKey('training_reminder_${type.name}'),
    label: NotificationStrings.label(type),
    subtitle: NotificationStrings.hint(type),
    value: on ? AppStrings.settingOn : AppStrings.settingOff,
    tone: on ? AppRowValueTone.on : AppRowValueTone.plain,
    chevron: false,
    toggled: on,
    onTap: () => onChanged(!on),
  );
}
