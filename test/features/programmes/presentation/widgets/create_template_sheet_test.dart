import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/programmes/application/list_saved_workouts_use_case.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/create_template_sheet.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _List implements ListSavedWorkoutsUseCase {
  _List(this.items);
  final List<SavedWorkoutListItem> items;
  @override
  Future<List<SavedWorkoutListItem>> execute() async => items;
}

SavedWorkoutListItem _item(String id, String name, SavedWorkoutStatus s) =>
    SavedWorkoutListItem(
      id: id,
      name: name,
      status: s,
      exerciseCount: 5,
      updatedAt: DateTime(2026, 12, 1),
      modalities: const [],
      focus: '',
      isFavorite: false,
    );

void main() {
  Future<List<CreateTemplateChoice?>> pump(
    WidgetTester tester,
    List<SavedWorkoutListItem> items,
  ) async {
    final results = <CreateTemplateChoice?>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.listSavedWorkoutsUseCaseProvider.overrideWith(
            (ref) => _List(items),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, _) => Scaffold(
                  body: TextButton(
                    onPressed: () async => results.add(
                      await AppSheetPanel.show<CreateTemplateChoice>(
                        context,
                        const CreateTemplateSheet(),
                      ),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  FilledButton open(WidgetTester tester) => tester.widget<FilledButton>(
    find.byKey(const ValueKey('create_template_open')),
  );

  testWidgets('an empty start needs a name, then returns it', (tester) async {
    final results = await pump(tester, const []);
    expect(open(tester).onPressed, isNull);
    expect(find.text(PlanStrings.noWorkoutsToCopy), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('create_template_name')),
        matching: find.byType(TextField),
      ),
      '  Push day ',
    );
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const ValueKey('create_template_open')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create_template_open')));
    await tester.pumpAndSettle();
    expect(results.single, (name: 'Push day', copyOfId: null));
  });

  testWidgets('copy lists active workouts and names the copy', (tester) async {
    final results = await pump(tester, [
      _item('a', 'Push A', SavedWorkoutStatus.active),
      _item('b', 'Old', SavedWorkoutStatus.archived),
    ]);
    expect(find.text(PlanStrings.workoutsToChoose(1)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('create_template_copy')));
    await tester.pumpAndSettle();
    expect(find.text('Old'), findsNothing);
    expect(open(tester).onPressed, isNull);

    await tester.ensureVisible(
      find.byKey(const ValueKey('create_template_workout_a')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create_template_workout_a')));
    await tester.pumpAndSettle();
    expect(find.text('Push A (copy)'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('create_template_open')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create_template_open')));
    await tester.pumpAndSettle();
    expect(results.single, (name: 'Push A (copy)', copyOfId: 'a'));
  });
}
