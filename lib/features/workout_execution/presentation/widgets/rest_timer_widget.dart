import 'dart:async';

import 'package:clock/clock.dart';

import 'package:aedify/features/workout_execution/data/rest_timer_alerts.dart';
import 'package:aedify/features/workout_execution/presentation/workout_runner_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Inline rest card: countdown ring, remaining time, +15s and skip.
///
/// Counts down to an end time rather than ticking a counter, so the time is
/// right when the app comes back from the background. While the app is in
/// the background a notification is scheduled for the end time; in the app,
/// the chime plays instead.
class RestTimerWidget extends StatefulWidget {
  const RestTimerWidget({
    super.key,
    required this.seconds,
    required this.onDismiss,
    this.vibrate = false,
    this.sound = false,
    this.alerts,
    this.now,
  });

  final int seconds;
  final VoidCallback onDismiss;

  /// Vibrates when the countdown runs out (not when rest is skipped).
  final bool vibrate;

  /// Plays the chime when the countdown runs out in the app, and lets the
  /// background notification make a sound.
  final bool sound;

  /// The chime and background notification; none in tests that leave it out.
  final RestTimerAlerts? alerts;

  /// The clock, for tests.
  final DateTime Function()? now;

  @override
  State<RestTimerWidget> createState() => _RestTimerWidgetState();
}

class _RestTimerWidgetState extends State<RestTimerWidget>
    with WidgetsBindingObserver {
  static const int _maximumRestSeconds = 300;

  late final ValueNotifier<int> _remaining;
  late final ValueNotifier<int> _total;
  late DateTime _endsAt;
  Timer? _timer;
  bool _dismissed = false;
  bool _scheduled = false;

  DateTime _now() => widget.now?.call() ?? clock.now();

  int _secondsLeft() {
    final left = _endsAt.difference(_now()).inMilliseconds;
    if (left <= 0) return 0;
    return ((left + Duration.millisecondsPerSecond - 1) ~/
            Duration.millisecondsPerSecond)
        .clamp(0, _maximumRestSeconds);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final seconds = widget.seconds.clamp(0, _maximumRestSeconds);
    _endsAt = _now().add(Duration(seconds: seconds));
    _remaining = ValueNotifier<int>(seconds);
    _total = ValueNotifier<int>(seconds);
    if (seconds > 0) unawaited(widget.alerts?.prepare());
    _startTimer();
  }

  @override
  void didUpdateWidget(RestTimerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.seconds != oldWidget.seconds) {
      final seconds = widget.seconds.clamp(0, _maximumRestSeconds);
      _endsAt = _now().add(Duration(seconds: seconds));
      _remaining.value = seconds;
      _total.value = seconds;
      _startTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_dismissed) return;
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        if (!_scheduled && _secondsLeft() > 0) {
          _scheduled = true;
          unawaited(
            widget.alerts?.schedule(
              _endsAt,
              sound: widget.sound,
              vibrate: widget.vibrate,
            ),
          );
        }
      case AppLifecycleState.resumed:
        _cancelScheduled();
        _remaining.value = _secondsLeft();
        // Rest ran out while away: the notification already told them.
        if (_remaining.value == 0) _finishTimer();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  void _cancelScheduled() {
    if (!_scheduled) return;
    _scheduled = false;
    unawaited(widget.alerts?.cancel());
  }

  void _startTimer() {
    _timer?.cancel();
    _cancelScheduled();
    _dismissed = false;
    if (_remaining.value == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _remaining.value == 0) _finishTimer();
      });
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _scheduled) return;
      _remaining.value = _secondsLeft();
      if (_remaining.value == 0) _ranOut();
    });
  }

  /// The countdown ran out with the app open.
  void _ranOut() {
    if (_dismissed) return;
    if (widget.vibrate) HapticFeedback.vibrate();
    if (widget.sound) unawaited(widget.alerts?.chime());
    _finishTimer();
  }

  void _finishTimer() {
    _timer?.cancel();
    _cancelScheduled();
    if (!mounted || _dismissed) return;
    _dismissed = true;
    widget.onDismiss();
  }

  void _adjust(int delta) {
    if (_dismissed) return;
    final left = _secondsLeft();
    final next = (left + delta).clamp(0, _maximumRestSeconds);
    // Shift the end rather than restarting it, so the countdown keeps its
    // place within the second.
    _endsAt = _endsAt.add(Duration(seconds: next - left));
    _remaining.value = next;
    if (next > _total.value) _total.value = next;
    if (next == 0) _finishTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _cancelScheduled();
    _remaining.dispose();
    _total.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onHero = context.semanticColors.onHero;
    final timeStyle = AppTextStyles.headlineMd.copyWith(
      color: onHero,
      fontSize: AppWorkoutRunnerTokens.restTimeFontSize,
      height: AppWorkoutRunnerTokens.restTimeLineHeight,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final ring = _RestTimerRing(remaining: _remaining, total: _total);
    final readout = ValueListenableBuilder<int>(
      valueListenable: _remaining,
      builder: (context, value, _) => ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.rest,
              style: AppTextStyles.labelSm.copyWith(
                color: onHero.withValues(
                  alpha: AppWorkoutRunnerTokens.restLabelOpacity,
                ),
                fontWeight: FontWeight.w400,
              ),
            ),
            AppWhiteSpace.hXxs,
            Text(
              _RestTimerFormatter.format(value),
              maxLines: 1,
              style: timeStyle,
            ),
          ],
        ),
      ),
    );
    final add = _RestPill(
      key: const ValueKey<String>('workout_runner_rest_add'),
      label: AppStrings.restPlus15,
      semanticsLabel: WorkoutRunnerStrings.addFifteenSeconds,
      outlined: true,
      onPressed: () => _adjust(15),
    );
    final skip = _RestPill(
      key: const ValueKey<String>('workout_runner_rest_skip'),
      label: WorkoutRunnerStrings.skip,
      semanticsLabel: AppStrings.skipRest,
      outlined: false,
      onPressed: _finishTimer,
    );
    return Container(
      key: const ValueKey<String>('workout_runner_rest_timer'),
      padding: const EdgeInsetsDirectional.only(
        start: AppWorkoutRunnerTokens.restCardLeadingPadding,
        end: AppSpacing.md,
        top: AppSpacing.md,
        bottom: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: context.semanticColors.hero,
        borderRadius: BorderRadius.circular(AppWorkoutRunnerTokens.cardRadius),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final largeText =
              MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
              AppFontSizes.sm * AppWorkoutRunnerTokens.largeTextBreakpoint;
          final narrow =
              constraints.maxWidth < AppWorkoutRunnerTokens.restInlineMinWidth;
          if (largeText || narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ring,
                    AppWhiteSpace.wRoomy,
                    Expanded(child: readout),
                  ],
                ),
                AppWhiteSpace.hControlGap,
                Row(
                  children: [
                    Expanded(child: add),
                    AppWhiteSpace.wSm,
                    Expanded(child: skip),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              ring,
              AppWhiteSpace.wRoomy,
              Expanded(child: readout),
              AppWhiteSpace.wSm,
              add,
              AppWhiteSpace.wSm,
              skip,
            ],
          );
        },
      ),
    );
  }
}

class _RestTimerRing extends StatelessWidget {
  const _RestTimerRing({required this.remaining, required this.total});

  final ValueListenable<int> remaining;
  final ValueListenable<int> total;

  @override
  Widget build(BuildContext context) {
    final onHero = context.semanticColors.onHero;
    final accent = context.colorScheme.primary;
    return ValueListenableBuilder<int>(
      valueListenable: remaining,
      builder: (context, value, _) {
        final whole = total.value <= 0 ? 1 : total.value;
        final timerLabel = _RestTimerFormatter.format(value);
        return Semantics(
          label: AppStrings.restTimeRemaining(timerLabel),
          child: SizedBox.square(
            key: const ValueKey<String>('workout_runner_rest_timer_ring'),
            dimension: AppWorkoutRunnerTokens.restRingSize,
            child: CircularProgressIndicator(
              value: (value / whole).clamp(0.0, 1.0),
              strokeWidth: AppWorkoutRunnerTokens.restRingStroke,
              strokeCap: StrokeCap.round,
              color: accent,
              backgroundColor: onHero.withValues(
                alpha: AppWorkoutRunnerTokens.restRingTrackOpacity,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RestPill extends StatelessWidget {
  const _RestPill({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.outlined,
    required this.onPressed,
  });

  final String label;
  final String semanticsLabel;
  final bool outlined;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final onHero = context.semanticColors.onHero;
    const minimumSize = Size(
      AppWorkoutRunnerTokens.headerControlSize,
      AppWorkoutRunnerTokens.headerControlSize,
    );
    const padding = EdgeInsets.symmetric(
      horizontal: AppWorkoutRunnerTokens.restPillPadding,
    );
    final textStyle = AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.sm);
    final child = Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Text(label, maxLines: 1, textAlign: TextAlign.center),
    );
    if (outlined) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: onHero,
          side: BorderSide(color: onHero, width: AppSizing.divider),
          minimumSize: minimumSize,
          padding: padding,
          shape: const StadiumBorder(),
          textStyle: textStyle,
        ),
        child: child,
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: context.colorScheme.primary,
        foregroundColor: context.colorScheme.onPrimary,
        minimumSize: minimumSize,
        padding: padding,
        shape: const StadiumBorder(),
        textStyle: textStyle,
      ),
      child: child,
    );
  }
}

abstract final class _RestTimerFormatter {
  static String format(int totalSeconds) {
    final minutes = totalSeconds ~/ Duration.secondsPerMinute;
    final seconds = totalSeconds.remainder(Duration.secondsPerMinute);
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}
