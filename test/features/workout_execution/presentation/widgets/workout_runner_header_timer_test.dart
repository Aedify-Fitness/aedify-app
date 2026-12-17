import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/rest_timer_widget.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_duration_timer.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_header.dart';
import 'package:aedify/features/workout_execution/presentation/workout_runner_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

abstract final class _TimerFixtures {
  static final startedAt = DateTime(2026, 10, 24, 10);

  static Widget app(Widget child, {bool dark = false, double scale = 1}) {
    return MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  static Finder key(String key) => find.byKey(ValueKey<String>(key));

  static void surface(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  static WorkoutRunnerHeader header({
    String workoutTitle = 'Upper strength',
    required VoidCallback onClose,
    VoidCallback? onFinish,
    List<WorkoutRunnerProgressState> progress = const [
      WorkoutRunnerProgressState.done,
      WorkoutRunnerProgressState.current,
      WorkoutRunnerProgressState.todo,
    ],
  }) => WorkoutRunnerHeader(
    workoutTitle: workoutTitle,
    workoutStartedAt: startedAt,
    isPaused: true,
    pausedDurationSeconds: 3723,
    onClose: onClose,
    onFinish: onFinish,
    progress: progress,
  );
}

void main() {
  testWidgets(
    'header shows the workout, elapsed clock, minimise, finish and progress',
    (tester) async {
      _TimerFixtures.surface(tester, const Size(390, 844));
      var closed = 0;
      var finished = 0;
      await tester.pumpWidget(
        _TimerFixtures.app(
          _TimerFixtures.header(
            onClose: () => closed++,
            onFinish: () => finished++,
          ),
        ),
      );
      expect(find.text('Upper strength'), findsOneWidget);
      expect(find.text('01:02:03'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      final close = _TimerFixtures.key('workout_runner_close_button');
      final finish = _TimerFixtures.key('workout_runner_finish');
      for (final control in [close, finish]) {
        expect(tester.getSize(control).height, greaterThanOrEqualTo(44));
      }
      expect(
        tester.getSemantics(close),
        isSemantics(
          isButton: true,
          hasTapAction: true,
          tooltip: WorkoutRunnerStrings.minimiseWorkout,
        ),
      );
      expect(
        tester.getSemantics(
          _TimerFixtures.key('workout_runner_progress_strip'),
        ),
        isSemantics(label: WorkoutRunnerStrings.exerciseProgress(2, 3)),
      );
      await tester.tap(close);
      await tester.tap(finish);
      expect(closed, 1);
      expect(finished, 1);
    },
  );

  testWidgets('finish is disabled while a set is being logged', (tester) async {
    await tester.pumpWidget(
      _TimerFixtures.app(_TimerFixtures.header(onClose: () {})),
    );
    expect(
      tester.getSemantics(_TimerFixtures.key('workout_runner_finish')),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
  });

  for (final dark in [false, true]) {
    testWidgets(
      'header keeps the clock under a long workout title at 320px/2x in ${dark ? 'dark' : 'light'}',
      (tester) async {
        _TimerFixtures.surface(tester, const Size(320, 568));
        const title = 'Upper body hypertrophy with long accessory finisher';
        await tester.pumpWidget(
          _TimerFixtures.app(
            _TimerFixtures.header(workoutTitle: title, onClose: () {}),
            dark: dark,
            scale: 2,
          ),
        );
        expect(tester.takeException(), isNull);
        final titleRect = tester.getRect(find.text(title));
        final duration = _TimerFixtures.key('workout_runner_duration_timer');
        expect(
          tester.getRect(duration).top,
          greaterThanOrEqualTo(titleRect.bottom),
        );
        expect(tester.widget<Text>(duration).style!.fontFamily, 'InterTight');
      },
    );

    testWidgets(
      'rest card stacks its controls at 320px/2x with real touch targets in ${dark ? 'dark' : 'light'}',
      (tester) async {
        _TimerFixtures.surface(tester, const Size(320, 568));
        await tester.pumpWidget(
          _TimerFixtures.app(
            RestTimerWidget(seconds: 90, onDismiss: () {}),
            dark: dark,
            scale: 2,
          ),
        );
        expect(find.text('01:30'), findsOneWidget);
        expect(find.text(AppStrings.rest), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        for (final key in [
          'workout_runner_rest_add',
          'workout_runner_rest_skip',
        ]) {
          final control = _TimerFixtures.key(key);
          await tester.ensureVisible(control);
          expect(
            tester.getSize(control).shortestSide,
            greaterThanOrEqualTo(44),
          );
        }
        expect(
          tester.getRect(_TimerFixtures.key('workout_runner_rest_skip')).top,
          greaterThan(
            tester
                .getRect(_TimerFixtures.key('workout_runner_rest_timer_ring'))
                .bottom,
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('rest card keeps the ring, time and actions on one row', (
    tester,
  ) async {
    _TimerFixtures.surface(tester, const Size(390, 844));
    await tester.pumpWidget(
      _TimerFixtures.app(RestTimerWidget(seconds: 90, onDismiss: () {})),
    );
    final ring = _TimerFixtures.key('workout_runner_rest_timer_ring');
    expect(tester.getSize(ring), const Size.square(64));
    final skip = _TimerFixtures.key('workout_runner_rest_skip');
    final add = _TimerFixtures.key('workout_runner_rest_add');
    expect(tester.getCenter(skip).dy, closeTo(tester.getCenter(ring).dy, 1));
    expect(tester.getRect(add).left, greaterThan(tester.getRect(ring).right));
    expect(tester.getRect(skip).left, greaterThan(tester.getRect(add).right));
    expect(
      tester.getSemantics(ring),
      isSemantics(label: AppStrings.restTimeRemaining('01:30')),
    );
    expect(
      tester.getSemantics(add),
      isSemantics(
        label: WorkoutRunnerStrings.addFifteenSeconds,
        isButton: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('rest adjustments cap at five minutes and zero dismisses once', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      _TimerFixtures.app(
        RestTimerWidget(seconds: 299, onDismiss: () => dismissed++),
      ),
    );
    await tester.tap(_TimerFixtures.key('workout_runner_rest_add'));
    await tester.pump();
    expect(find.text('05:00'), findsOneWidget);
    await tester.tap(_TimerFixtures.key('workout_runner_rest_add'));
    await tester.pump();
    expect(find.text('05:00'), findsOneWidget);
    await tester.pumpWidget(
      _TimerFixtures.app(
        RestTimerWidget(seconds: 10, onDismiss: () => dismissed++),
      ),
    );
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('00:00'), findsOneWidget);
    expect(dismissed, 1);
    await tester.pump(const Duration(minutes: 1));
    await tester.tap(_TimerFixtures.key('workout_runner_rest_skip'));
    expect(dismissed, 1);
  });

  testWidgets('skip cancels the countdown and cannot complete twice', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      _TimerFixtures.app(
        RestTimerWidget(seconds: 2, onDismiss: () => dismissed++),
      ),
    );
    await tester.tap(_TimerFixtures.key('workout_runner_rest_skip'));
    await tester.pump(const Duration(seconds: 3));
    expect(dismissed, 1);
    expect(find.text('00:02'), findsOneWidget);
  });

  testWidgets(
    'new rest duration restarts after completion and zero completes safely',
    (tester) async {
      var dismissed = 0;
      Widget rest(int seconds) => _TimerFixtures.app(
        RestTimerWidget(seconds: seconds, onDismiss: () => dismissed++),
      );
      await tester.pumpWidget(rest(1));
      await tester.pump(const Duration(seconds: 1));
      expect(dismissed, 1);
      await tester.pumpWidget(rest(30));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:29'), findsOneWidget);
      await tester.pumpWidget(rest(0));
      expect(dismissed, 2);
      await tester.pump(const Duration(seconds: 1));
      expect(dismissed, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'elapsed clock resynchronizes after app resume and freezes when paused',
    (tester) async {
      var now = _TimerFixtures.startedAt.add(const Duration(seconds: 61));
      Widget timer({bool paused = false}) => _TimerFixtures.app(
        WorkoutDurationTimer(
          startedAt: _TimerFixtures.startedAt,
          isPaused: paused,
          pausedDurationSeconds: paused ? 61 : null,
          now: () => now,
        ),
      );
      await tester.pumpWidget(timer());
      expect(find.text('01:01'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2));
      await tester.pump(const Duration(minutes: 2));
      expect(find.text('01:01'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('03:01'), findsOneWidget);
      await tester.pumpWidget(timer(paused: true));
      now = now.add(const Duration(minutes: 2));
      await tester.pump(const Duration(minutes: 2));
      expect(find.text('01:01'), findsOneWidget);
      expect(
        tester.getSemantics(
          _TimerFixtures.key('workout_runner_duration_timer'),
        ),
        isSemantics(label: AppStrings.timeElapsedLabel('01:01')),
      );
    },
  );
}
