import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_word_fit_text.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const scale = 2.0;
  final lineHeight =
      AppTextStyles.headlineMd.fontSize! *
      (AppTextStyles.headlineMd.height ?? 1.2) *
      scale;

  Future<Size> headerTitle(WidgetTester tester, Widget header) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(body: header),
      ),
    );
    expect(tester.takeException(), isNull);
    return tester.getSize(find.byType(AppWordFitText));
  }

  testWidgets('a title whose words fit is drawn at full size', (tester) async {
    const title = 'Upper body day';
    final size = await headerTitle(
      tester,
      const AppPageHeader(title: title, showBack: false),
    );
    expect(find.text(title), findsOneWidget);
    expect(size, tester.getSize(find.text(title)));
  });

  testWidgets('a word too wide for the line shrinks instead of breaking', (
    tester,
  ) async {
    const title = 'Hypertrophyprogramme';
    final size = await headerTitle(
      tester,
      const AppPageHeader(title: title, showBack: false),
    );
    expect(find.text(title), findsOneWidget);
    expect(size.width, lessThanOrEqualTo(320));
    // One line: the word was not split across two.
    expect(size.height, lessThan(lineHeight));
  });

  testWidgets('works inside an intrinsic-height parent', (tester) async {
    await headerTitle(
      tester,
      const IntrinsicHeight(
        child: Column(children: [AppPageHeader(title: 'Hypertrophyprogramme')]),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
