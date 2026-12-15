import 'package:cv_helper_app/screens/cv_form_screen.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('close and reopen restores the saved step and contact data', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Widget launcher() => MaterialApp(
      theme: craftTheme,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => CvFormScreen.openLocal(context),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(launcher());
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Ama Mensah');
    await tester.enterText(find.byType(TextFormField).at(1), 'ama@example.com');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect((await CraftDraftStore.read())?.step, 1);

    await tester.pumpWidget(launcher());
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Back'));
    await tester.pumpAndSettle();
    expect(find.text('Ama Mensah'), findsOneWidget);
    expect(find.text('ama@example.com'), findsOneWidget);
  }, skip: !const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW'));
}
