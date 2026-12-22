import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aedify/features/programmes/presentation/widgets/add_week_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/discard_programme_changes_dialog.dart';
import 'package:aedify/features/programmes/presentation/widgets/active_programme_warning_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';

Widget _routerApp(Widget child) {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (context, state) => child)],
  );

  return MaterialApp.router(routerConfig: router);
}

Future<bool?> _showDialog(WidgetTester tester, Widget dialog) async {
  bool? result;
  await tester.pumpWidget(
    _routerApp(
      Builder(
        builder: (context) {
          return ElevatedButton(
            onPressed: () async {
              result = await showDialog<bool>(
                context: context,
                builder: (_) => dialog,
              );
            },
            child: const Text('Open'),
          );
        },
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pump();
  await tester.pump();
  return result;
}

void main() {
  group('AddWeekDialog', () {
    testWidgets('displays add week title', (tester) async {
      await _showDialog(tester, const AddWeekDialog());
      expect(find.text(AppStrings.addWeek), findsWidgets);
    });

    testWidgets('returns true when add button is tapped', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _routerApp(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => const AddWeekDialog(),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.widgetWithText(FilledButton, AppStrings.addWeek));
      await tester.pump();
      await tester.pump();
      expect(result, isTrue);
    });

    testWidgets('returns false when cancel is tapped', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _routerApp(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => const AddWeekDialog(),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pump();
      await tester.pump();
      expect(result, isFalse);
    });
  });

  group('DiscardProgrammeChangesDialog', () {
    testWidgets('displays discard warning', (tester) async {
      await _showDialog(tester, const DiscardProgrammeChangesDialog());
      expect(find.text(AppStrings.unsavedProgrammeChanges), findsWidgets);
    });

    testWidgets('explains what is lost for a new and an edited programme', (
      tester,
    ) async {
      await _showDialog(
        tester,
        const DiscardProgrammeChangesDialog(isNew: true),
      );
      expect(find.text(DialogStrings.leaveNewProgramMessage), findsOneWidget);
      await _showDialog(tester, const DiscardProgrammeChangesDialog());
      expect(
        find.text(AppStrings.unsavedProgrammeChangesMessage),
        findsOneWidget,
      );
    });

    testWidgets('returns true when discard is tapped', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _routerApp(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => const DiscardProgrammeChangesDialog(),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text(AppStrings.discardProgrammeChanges));
      await tester.pump();
      await tester.pump();
      expect(result, isTrue);
    });

    testWidgets('returns false when cancel is tapped', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _routerApp(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => const DiscardProgrammeChangesDialog(),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text(DialogStrings.keepBuilding));
      await tester.pump();
      await tester.pump();
      expect(result, isFalse);
    });
  });

  group('ActiveProgrammeWarningDialog', () {
    testWidgets('displays warning', (tester) async {
      await _showDialog(tester, const ActiveProgrammeWarningDialog());
      expect(find.text(DialogStrings.activeProgramTitle), findsOneWidget);
      expect(find.text(DialogStrings.activeProgramMessage), findsOneWidget);
    });

    testWidgets('returns true when continue is tapped', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _routerApp(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => const ActiveProgrammeWarningDialog(),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text(DialogStrings.continueEditing));
      await tester.pump();
      await tester.pump();
      expect(result, isTrue);
    });

    testWidgets('returns false when cancel is tapped', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _routerApp(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => const ActiveProgrammeWarningDialog(),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pump();
      await tester.pump();
      expect(result, isFalse);
    });
  });
}
