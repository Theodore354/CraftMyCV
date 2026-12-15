import 'package:cv_helper_app/screens/cv_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openPreview(WidgetTester tester) async {
    final preview = find.text('Preview & Enhance');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      preview,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(preview);
    await tester.pumpAndSettle();
  }

  testWidgets('empty required fields block preview after scrolling', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 460));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: CvFormScreen()));
    await openPreview(tester);
    expect(find.text('Create CV'), findsOneWidget);
    expect(find.text('Preview'), findsNothing);
  });

  testWidgets('name and email reach the CV preview after scrolling', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 460));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: CvFormScreen()));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter full name'),
      'Sample Applicant',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter email'),
      'sample@example.test',
    );
    await openPreview(tester);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Sample Applicant'), findsOneWidget);
    expect(find.textContaining('sample@example.test'), findsOneWidget);
  });
}
