import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/features/ai_infrastructure/application/reference_files_controller.dart';
import 'package:aedify/features/settings/data_settings_strings.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Settings → Reference files: which bundled guides AI requests may use.
class ReferenceFilesScreen extends ConsumerWidget {
  const ReferenceFilesScreen({super.key});

  Future<void> _set(
    BuildContext context,
    WidgetRef ref,
    ReferenceFile file, {
    required bool included,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(ReferenceFilesController.provider.notifier)
          .setIncluded(file, included: included);
    } catch (_) {
      ref.invalidate(ReferenceFilesController.provider);
      if (!messenger.mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text(DataSettingsStrings.referenceFilesUnavailable),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final excluded = ref.watch(ReferenceFilesController.provider).asData?.value;
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppAccountTokens.pagePadding,
            vertical: AppAccountTokens.pageTop,
          ),
          children: [
            const AppPageHeader(title: DataSettingsStrings.referenceFiles),
            AppWhiteSpace.hMd,
            Text(
              DataSettingsStrings.referenceFilesIntro,
              style: AppTextStyles.bodySm.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            AppWhiteSpace.hMd,
            if (excluded != null)
              AppGroupCard(
                children: [
                  for (final file in ReferenceFile.values)
                    _FileRow(
                      file: file,
                      included: !excluded.contains(file),
                      onChanged: (included) =>
                          _set(context, ref, file, included: included),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.file,
    required this.included,
    required this.onChanged,
  });

  final ReferenceFile file;
  final bool included;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => AppGroupRow(
    key: ValueKey('reference_file_${file.name}'),
    label: DataSettingsStrings.title(file),
    subtitle: DataSettingsStrings.description(file),
    value: included ? AppStrings.settingOn : AppStrings.settingOff,
    tone: included ? AppRowValueTone.on : AppRowValueTone.plain,
    chevron: false,
    toggled: included,
    onTap: () => onChanged(!included),
  );
}
