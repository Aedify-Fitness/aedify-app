import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/application/exercise_step_audio_controller.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_step_audio_state.dart';
import 'package:aedify/features/exercise_library/exercise_detail_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// "Instructions" with a Play audio pill and numbered steps.
///
/// The pill reads every step; tapping a step reads just that step.
class ExerciseDetailInstructions extends ConsumerWidget {
  const ExerciseDetailInstructions({super.key, required this.detail});

  final ExerciseDetailViewData detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final states = ref.watch(AppProviders.exerciseStepAudioControllerProvider);
    final controller = ref.read(
      AppProviders.exerciseStepAudioControllerProvider.notifier,
    );
    final allState =
        states[ExerciseStepAudioController.allStepsKey(detail.id)] ??
        const ExerciseStepAudioState.idle();
    final unavailable = states.entries.any(
      (e) =>
          e.key.startsWith('${detail.id}:') &&
          e.value.phase == ExerciseStepAudioPhase.unavailable,
    );
    final cs = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            Semantics(
              header: true,
              child: Text(
                AppStrings.instructions,
                style: AppTextStyles.headlineSm.copyWith(
                  fontSize: AppFontSizes.headline,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
            ),
            if (detail.steps.isNotEmpty)
              _PlayAllPill(
                speaking: allState.phase == ExerciseStepAudioPhase.speaking,
                onPressed: () {
                  if (allState.phase == ExerciseStepAudioPhase.speaking) {
                    controller.stopAll(detail.id);
                  } else {
                    controller.playAll(
                      exerciseId: detail.id,
                      steps: detail.steps,
                      describeStep: (number, text) =>
                          '${AppStrings.exerciseStepLabel(number)}. $text',
                    );
                  }
                },
              ),
          ],
        ),
        if (unavailable) ...[
          AppWhiteSpace.hXs,
          Semantics(
            liveRegion: true,
            child: Text(
              ExerciseDetailStrings.audioUnavailable,
              style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
        const SizedBox(height: AppExerciseDetailTokens.innerGap),
        if (detail.steps.isEmpty)
          Text(
            AppStrings.customExerciseNoSteps,
            style: AppTextStyles.bodyMd.copyWith(color: cs.onSurfaceVariant),
          )
        else
          for (final (index, text) in detail.steps.indexed)
            _InstructionStep(
              number: index + 1,
              text: text,
              state:
                  states['${detail.id}:$index'] ??
                  const ExerciseStepAudioState.idle(),
              onTap: () {
                final phase = states['${detail.id}:$index']?.phase;
                if (phase == ExerciseStepAudioPhase.speaking) {
                  controller.stop(detail.id, index);
                } else {
                  controller.playStep(
                    exerciseId: detail.id,
                    stepIndex: index,
                    text: text,
                  );
                }
              },
            ),
      ],
    );
  }
}

class _PlayAllPill extends StatelessWidget {
  const _PlayAllPill({required this.speaking, required this.onPressed});

  final bool speaking;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      button: true,
      toggled: speaking,
      child: Material(
        key: const ValueKey('exercise_detail_play_audio'),
        color: context.semanticColors.surface2,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppExerciseDetailTokens.audioPillHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.controlGap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    speaking ? OutlinedSvgAssets.stop : OutlinedSvgAssets.play,
                    width: AppExerciseDetailTokens.audioIcon,
                    height: AppExerciseDetailTokens.audioIcon,
                    colorFilter: ColorFilter.mode(
                      cs.onSurface,
                      BlendMode.srcIn,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.snug),
                  Flexible(
                    child: Text(
                      speaking
                          ? ExerciseDetailStrings.stopAudio
                          : ExerciseDetailStrings.playAudio,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.label,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InstructionStep extends StatelessWidget {
  const _InstructionStep({
    required this.number,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final int number;
  final String text;
  final ExerciseStepAudioState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final active = state.isBusy;
    final loading =
        state.phase == ExerciseStepAudioPhase.checkingCache ||
        state.phase == ExerciseStepAudioPhase.generating;
    return Semantics(
      button: true,
      selected: active,
      hint: active
          ? AppStrings.stopStepAudio
          : ExerciseDetailStrings.playStep(number),
      child: InkWell(
        key: ValueKey(
          'exercise_step_${number - 1}_${active ? 'active' : 'idle'}',
        ),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.snug),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: AppExerciseDetailTokens.stepBadge,
                  height: AppExerciseDetailTokens.stepBadge,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? cs.primary
                        : context.semanticColors.surface2,
                  ),
                  child: loading
                      ? SizedBox.square(
                          dimension: AppExerciseDetailTokens.audioIcon,
                          child: CircularProgressIndicator(
                            strokeWidth: AppSizing.strokeWidth,
                            color: cs.onPrimary,
                          ),
                        )
                      : Text(
                          '$number',
                          style: AppTextStyles.labelMd.copyWith(
                            fontSize: AppFontSizes.label,
                            fontWeight: FontWeight.w600,
                            color: active ? cs.onPrimary : cs.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                ),
              ),
              AppWhiteSpace.wControlGap,
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppExerciseDetailTokens.stepTextTop,
                  ),
                  child: Text(
                    text,
                    style: AppTextStyles.bodyMd.copyWith(
                      fontSize: AppFontSizes.body,
                      height: AppExerciseDetailTokens.stepLineHeight,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
