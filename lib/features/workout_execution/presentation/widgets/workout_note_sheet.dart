import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/components/app_text_field.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A note editor on the v2 sheet: for the exercise (shown next time) or
/// for one set. [onSave] gets the trimmed text, null when blank, and
/// reports whether saving worked; the sheet closes when it did.
class WorkoutNoteSheet extends StatefulWidget {
  const WorkoutNoteSheet({
    super.key,
    required this.title,
    required this.initialNote,
    required this.onSave,
    this.subtitle,
    this.label = WorkoutSheetStrings.noteLabel,
  });

  final String title;
  final String? subtitle;
  final String label;
  final String? initialNote;
  final Future<bool> Function(String? note) onSave;

  static Future<void> show(BuildContext context, WorkoutNoteSheet sheet) =>
      AppSheetPanel.show<void>(context, sheet);

  @override
  State<WorkoutNoteSheet> createState() => _WorkoutNoteSheetState();
}

class _WorkoutNoteSheetState extends State<WorkoutNoteSheet> {
  late final _controller = TextEditingController(text: widget.initialNote);
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final text = _controller.text.trim();
    final saved = await widget.onSave(text.isEmpty ? null : text);
    if (!mounted) return;
    if (saved) {
      context.pop();
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: AppSheetPanel(
      title: widget.title,
      subtitle: widget.subtitle,
      children: [
        AppTextField(
          key: const ValueKey<String>('workout_runner_note_field'),
          controller: _controller,
          labelText: widget.label,
          minLines: 3,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
        ),
        if (_failed) ...[
          AppWhiteSpace.hSm,
          Text(
            WorkoutSheetStrings.noteSaveFailed,
            style: AppTextStyles.bodySm.copyWith(
              color: context.colorScheme.error,
            ),
          ),
        ],
        AppWhiteSpace.hMd,
        FilledButton(
          key: const ValueKey<String>('workout_runner_note_save'),
          style: AppPillButtons.primary(context).copyWith(
            minimumSize: const WidgetStatePropertyAll(
              Size.fromHeight(AppWorkoutSheetTokens.buttonHeight),
            ),
          ),
          onPressed: _saving ? null : _save,
          child: const Text(AppStrings.saveNote),
        ),
      ],
    ),
  );
}
