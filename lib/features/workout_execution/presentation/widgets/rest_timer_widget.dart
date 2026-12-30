import 'dart:async';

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
/// Ticks down once a second while the app is open. Ticks stop in the
/// background, so the real time away is subtracted when the app comes back,
/// and a notification is scheduled for the end in the meantime. In the app,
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

  /// The real clock, read only when the app leaves and returns; for tests.
  final DateTime Function()? now;

  @override
  State<RestTimerWidget> createState() => _RestTimerWidgetState();
}

class _RestTimerWidgetState extends State<RestTimerWidget>
    with WidgetsBindingObserver {
  static const int _maximumRestSeconds = 300;

  late final ValueNotifier<int> _remaining;
  late final ValueNotifier<int> _total;
  Timer? _timer;
  bool _dismissed = false;
  bool _scheduled = false;

  /// When the app left the foreground, from the real clock. Ticks stop in
  /// the background, so the real time away is subtracted on return.
  DateTime? _awaySince;

  DateTime _now() => widget.now?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _remaining = ValueNotifier<int>(
      widget.seconds.clamp(0, _maximumRestSeconds),
    );
    _total = ValueNotifier<int>(_remaining.value);
    if (_remaining.value > 0) unawaited(widget.alerts?.prepare());
    _startTimer();
  }

  @override
  void didUpdateWidget(RestTimerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.seconds != oldWidget.seconds) {
      _remaining.value = widget.seconds.clamp(0, _maximumRestSeconds);
      _total.value = _remaining.value;
      _startTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_dismissed) return;
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        if (_awaySince != null || _remaining.value == 0) return;
        final now = _now();
        _awaySince = now;
        _scheduled = true;
        unawaited(
          widget.alerts?.schedule(
            now.add(Duration(seconds: _remaining.value)),
            sound: widget.sound,
            vibrate: widget.vibrate,
          ),
        );
      case AppLifecycleState.resumed:
        final since = _awaySince;
        if (since == null) return;
        _awaySince = null;
        _cancelScheduled();
        final away = _now().difference(since).inSeconds;
        _remaining.value = (_remaining.value - away).clamp(
          0,
          _maximumRestSeconds,
        );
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
      // In the background the real time away is counted on return instead.
      if (!mounted || _awaySince != null) return;
      _remaining.value = (_remaining.value - 1).clamp(0, _maximumRestSeconds);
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
    final next = (_remaining.value + delta).clamp(0, _maximumRestSeconds);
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
