import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_input_service.dart';

/// Turns the form into prompt values. Holds only what the user chose here;
/// the profile is read by [AiOperationInputService].
abstract final class GenerationInputMapper {
  static AiOperationDraft toDraft(GenerationRequest request) {
    final note = _note(request);
    final days = request.sortedDays;
    final equipment = request.equipment.map((item) => item.dbValue).join(', ');
    return AiOperationDraft(
      goals: request.goals,
      equipment: request.equipment,
      requestNotes: request.isProgramme ? note : null,
      weeksTotal: request.isProgramme ? request.weeks : null,
      daysPerWeek: request.isProgramme ? days.length : null,
      focusGroups: request.isProgramme
          ? const {}
          : {for (final muscle in _muscles(request)) muscle.label},
      values: {
        'profile.goals': request.goals.map((goal) => goal.dbValue).join(', '),
        'profile.equipment': equipment,
        'profile.session_length_minutes': '${request.sessionMinutes}',
        'request.context_note': note,
        if (request.isProgramme) ...{
          'profile.training_days': '${days.length}',
          'profile.training_day_names': days.map((day) => day.name).join(', '),
          'request.weeks_total': '${request.weeks}',
          'request.weeks_total_or_default_12': '${request.weeks}',
          'request.days_per_week': '${days.length}',
          'request.periodisation_model': request.periodisation?.name,
        } else ...{
          'request.session_length_minutes': '${request.sessionMinutes}',
          'request.focus': _focus(request),
          'request.session_intent': _clean(request.intent),
          'request.equipment_or_profile_default': equipment,
          'request.include_warmup': '${request.includeWarmup}',
          'request.include_cooldown': '${request.includeCooldown}',
          'programme.active_today_or_none': request.replacesTodaysWorkout,
        },
      },
    );
  }

  static Set<BodymapBucket> _muscles(GenerationRequest request) =>
      request.muscles.isEmpty ? request.split.muscles : request.muscles;

  static String _focus(GenerationRequest request) => request.muscles.isEmpty
      ? request.split.prompt
      : request.muscles.map((muscle) => muscle.label.toLowerCase()).join(', ');

  static String? _note(GenerationRequest request) {
    final feedback = request.feedback;
    final parts = [
      if (_clean(request.note) case final note?) 'For this request: $note',
      if (feedback != null) ...[
        'Changes wanted: ${feedback.text.trim()}',
        if (feedback.previousOutline.isNotEmpty)
          'Previous draft:\n${feedback.previousOutline}',
      ],
    ];
    return parts.isEmpty ? null : parts.join('\n');
  }

  static String? _clean(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
