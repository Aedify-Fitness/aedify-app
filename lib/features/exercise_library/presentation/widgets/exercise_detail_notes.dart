import 'package:aedify/features/exercise_library/exercise_detail_strings.dart';
import 'package:aedify/shared/components/app_text_field.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// The Notes tab: one private, on-device note for this exercise.
class ExerciseDetailNotes extends StatefulWidget {
  const ExerciseDetailNotes({
    super.key,
    required this.initialNotes,
    required this.isSaving,
    required this.onSave,
  });

  final String initialNotes;
  final bool isSaving;
  final Future<void> Function(String notes) onSave;

  @override
  State<ExerciseDetailNotes> createState() => _ExerciseDetailNotesState();
}

class _ExerciseDetailNotesState extends State<ExerciseDetailNotes> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialNotes,
  );
  late String _saved = widget.initialNotes.trim();
  bool _justSaved = false;

  bool get _dirty => _controller.text.trim() != _saved;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _controller.text.trim();
    await widget.onSave(text);
    if (!mounted) return;
    setState(() {
      _saved = text;
      _justSaved = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          ExerciseDetailStrings.notesHint,
          style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
        ),
        AppWhiteSpace.hMd,
        AppTextField(
          key: const Key('exercise_detail_notes_field'),
          controller: _controller,
          hintText: AppStrings.typeYourNotesHere,
          minLines: 4,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          filled: true,
          fillColor: cs.surfaceContainerLowest,
          borderRadius: AppExerciseDetailTokens.cardRadius,
          borderColor: semantic.line,
          style: AppTextStyles.bodyMd.copyWith(
            fontSize: AppFontSizes.body,
            color: cs.onSurface,
          ),
          onChanged: (_) => setState(() => _justSaved = false),
        ),
        AppWhiteSpace.hMd,
        Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _justSaved
                      ? ExerciseDetailStrings.notesSaved
                      : _dirty
                      ? ExerciseDetailStrings.notesUnsaved
                      : '',
                  style: AppTextStyles.bodySm.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            FilledButton(
              key: const Key('exercise_detail_notes_save'),
              onPressed: _dirty && !widget.isSaving ? _save : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(
                  AppSizing.minTouchTarget,
                  AppExerciseDetailTokens.actionHeight,
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                shape: const StadiumBorder(),
                textStyle: AppTextStyles.labelMd.copyWith(
                  inherit: false,
                  fontSize: AppFontSizes.sm,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text(AppStrings.saveNote),
            ),
          ],
        ),
      ],
    );
  }
}
