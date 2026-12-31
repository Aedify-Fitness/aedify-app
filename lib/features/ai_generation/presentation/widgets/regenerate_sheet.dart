import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Asks what the next draft should do differently. Pops the wish.
class RegenerateSheet extends StatefulWidget {
  const RegenerateSheet({super.key});

  static Future<String?> show(BuildContext context) =>
      AppSheetPanel.show<String>(context, const RegenerateSheet());

  @override
  State<RegenerateSheet> createState() => _RegenerateSheetState();
}

class _RegenerateSheetState extends State<RegenerateSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: AppSheetPanel(
      title: AiGenerationStrings.regenerate,
      subtitle: AiGenerationStrings.regenerateBody,
      children: [
        ProgrammeTextField(
          key: const ValueKey('regenerate_text'),
          controller: _text,
          hint: AiGenerationStrings.regenerateHint,
          maxLines: 4,
          maxLength: GenerationRequest.maxNoteLength,
          onChanged: (_) => setState(() {}),
        ),
        FilledButton(
          key: const ValueKey('regenerate_submit'),
          style: AppPillButtons.primary(context),
          onPressed: _text.text.trim().isEmpty
              ? null
              : () => context.pop(_text.text.trim()),
          child: const Text(AiGenerationStrings.regenerateAction),
        ),
      ],
    ),
  );
}
