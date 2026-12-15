import 'package:cv_helper_app/screens/cv_form_screen.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('contact details survive navigating the four-step editor', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: craftTheme, home: const CvFormScreen()),
    );
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Ama Mensah');
    await tester.enterText(find.byType(TextFormField).at(1), 'ama@example.com');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 3 OF 4'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Preview CV'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.widgetWithText(TextButton, 'Back'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Ama Mensah'), findsOneWidget);
    expect(find.text('ama@example.com'), findsOneWidget);
  }, skip: !const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW'));
}
