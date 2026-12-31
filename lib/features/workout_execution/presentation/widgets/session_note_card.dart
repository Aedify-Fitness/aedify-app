import 'dart:async';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/lift_log/application/workout_history_providers.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The optional note on a finished workout (FR-5.6). It saves by itself
/// shortly after typing stops, and when the page closes.
class SessionNoteCard extends ConsumerStatefulWidget {
  const SessionNoteCard({
    super.key,
    required this.sessionId,
    required this.value,
  });

  final String sessionId;

  /// The stored note.
  final String? value;

  @override
  ConsumerState<SessionNoteCard> createState() => _SessionNoteCardState();
}

class _SessionNoteCardState extends ConsumerState<SessionNoteCard> {
  static const _pause = Duration(milliseconds: 600);
  static const _maxLength = 1000;

  late final _text = TextEditingController(text: widget.value);
  late final ProviderContainer _container;
  Timer? _timer;
  Future<void> _tail = Future.value();
  late String _saved;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _saved = widget.value ?? '';
    // Kept so a last save can still finish after this page is gone.
    _container = ProviderScope.containerOf(context, listen: false);
  }

  @override
  void didUpdateWidget(SessionNoteCard old) {
    super.didUpdateWidget(old);
    final value = widget.value ?? '';
    // The stored note arrived; never replace something being typed.
    if (widget.value != old.value && _text.text == _saved && value != _saved) {
      _saved = value;
      _text.text = value;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_text.text != _saved) unawaited(_save(_text.text));
    _text.dispose();
    super.dispose();
  }

  void _changed(String _) {
    _timer?.cancel();
    _timer = Timer(_pause, () => unawaited(_save(_text.text)));
  }

  Future<void> _save(String text) => _tail = _tail.then((_) async {
    if (text == _saved) return;
    var failed = false;
    try {
      await _container
          .read(AppProviders.workoutHistoryRepositoryProvider)
          .setSessionNotes(sessionId: widget.sessionId, notes: text);
      _saved = text;
      _container.invalidate(
        AppProviders.workoutHistoryDetailControllerProvider(widget.sessionId),
      );
      _container.invalidate(
        WorkoutHistoryProviders.completedSessionProvider(widget.sessionId),
      );
    } catch (_) {
      failed = true;
    }
    if (mounted && failed != _failed) setState(() => _failed = failed);
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSessionCompleteTokens.cardPadding),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: context.semanticColors.line),
        borderRadius: BorderRadius.circular(
          AppSessionCompleteTokens.cardRadius,
        ),
      ),
      child: TextField(
        key: const ValueKey('session_note_field'),
        controller: _text,
        onChanged: _changed,
        minLines: 1,
        maxLines: 5,
        maxLength: _maxLength,
        textCapitalization: TextCapitalization.sentences,
        style: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
        decoration: InputDecoration(
          labelText:
              '${AppStrings.sessionNotes} ${WorkoutHistoryStrings.optional}',
          counterText: '',
          errorText: _failed ? AppErrorStrings.sessionNoteSaveFailed : null,
          errorMaxLines: 3,
        ),
      ),
    );
  }
}
