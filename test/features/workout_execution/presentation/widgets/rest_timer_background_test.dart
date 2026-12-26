import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/workout_execution/data/rest_timer_alerts.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/rest_timer_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAlerts implements RestTimerAlerts {
  int prepared = 0;
  int chimes = 0;
  int cancels = 0;
  final scheduled = <({DateTime at, bool sound, bool vibrate})>[];

  @override
  Future<void> prepare() async => prepared++;

  @override
  Future<void> chime() async => chimes++;

  @override
  Future<void> schedule(
    DateTime at, {
    required bool sound,
    required bool vibrate,
  }) async => scheduled.add((at: at, sound: sound, vibrate: vibrate));

  @override
  Future<void> cancel() async => cancels++;
}

/// A clock the test moves by hand, standing in for time spent in the
/// background while no timers run.
class _Clock {
  DateTime value = DateTime(2026, 12, 26, 9);
  DateTime call() => value;
}

abstract final class _Fixtures {
  static Widget app(Widget child) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  static Finder key(String key) => find.byKey(ValueKey<String>(key));

  static void lifecycle(WidgetTester tester, List<AppLifecycleState> states) {
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  static const toBackground = [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  static const toForeground = [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ];
}

void main() {
  late _FakeAlerts alerts;
  late _Clock clock;
  late int dismissed;

  setUp(() {
    alerts = _FakeAlerts();
    clock = _Clock();
    dismissed = 0;
  });

  Future<void> pumpTimer(
    WidgetTester tester, {
    int seconds = 90,
    bool sound = true,
    bool vibrate = false,
  }) => tester.pumpWidget(
    _Fixtures.app(
      RestTimerWidget(
        seconds: seconds,
        onDismiss: () => dismissed++,
        sound: sound,
        vibrate: vibrate,
        alerts: alerts,
        now: clock.call,
      ),
    ),
  );

  testWidgets('starting rest asks for alert permissions once', (tester) async {
    await pumpTimer(tester);
    expect(alerts.prepared, 1);
  });

  testWidgets(
    'time spent in the background counts; ending there dismisses quietly',
    (tester) async {
      await pumpTimer(tester, vibrate: true);
      _Fixtures.lifecycle(tester, _Fixtures.toBackground);
      expect(alerts.scheduled, hasLength(1));
      expect(
        alerts.scheduled.single.at,
        clock.value.add(const Duration(seconds: 90)),
      );
      expect(alerts.scheduled.single.sound, isTrue);
      expect(alerts.scheduled.single.vibrate, isTrue);

      clock.value = clock.value.add(const Duration(minutes: 2));
      _Fixtures.lifecycle(tester, _Fixtures.toForeground);
      await tester.pump();
      expect(dismissed, 1);
      expect(alerts.cancels, 1);
      // The notification already alerted; no chime on return.
      expect(alerts.chimes, 0);
    },
  );

  testWidgets('returning before the end shows the real time left', (
    tester,
  ) async {
    await pumpTimer(tester);
    _Fixtures.lifecycle(tester, _Fixtures.toBackground);
    clock.value = clock.value.add(const Duration(seconds: 30));
    _Fixtures.lifecycle(tester, _Fixtures.toForeground);
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);
    expect(alerts.cancels, 1);
    expect(dismissed, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('running out in the app plays the chime', (tester) async {
    await pumpTimer(tester, seconds: 2);
    clock.value = clock.value.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(dismissed, 1);
    expect(alerts.chimes, 1);
    expect(alerts.scheduled, isEmpty);
  });

  testWidgets('no chime when the sound switch is off', (tester) async {
    await pumpTimer(tester, seconds: 2, sound: false);
    clock.value = clock.value.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(dismissed, 1);
    expect(alerts.chimes, 0);
  });

  testWidgets('skip is silent and removes a scheduled notification', (
    tester,
  ) async {
    await pumpTimer(tester);
    _Fixtures.lifecycle(tester, _Fixtures.toBackground);
    _Fixtures.lifecycle(tester, _Fixtures.toForeground);
    _Fixtures.lifecycle(tester, _Fixtures.toBackground);
    expect(alerts.scheduled, hasLength(2));
    await tester.tap(_Fixtures.key('workout_runner_rest_skip'));
    expect(dismissed, 1);
    expect(alerts.cancels, 2);
    expect(alerts.chimes, 0);
    _Fixtures.lifecycle(tester, _Fixtures.toForeground);
  });

  testWidgets('+15s moves the time a later notification is scheduled for', (
    tester,
  ) async {
    await pumpTimer(tester);
    await tester.tap(_Fixtures.key('workout_runner_rest_add'));
    await tester.pump();
    _Fixtures.lifecycle(tester, _Fixtures.toBackground);
    expect(
      alerts.scheduled.single.at,
      clock.value.add(const Duration(seconds: 105)),
    );
    _Fixtures.lifecycle(tester, _Fixtures.toForeground);
    await tester.pumpWidget(const SizedBox());
  });
}
