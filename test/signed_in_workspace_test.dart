import 'package:cv_helper_app/screens/craft_ios_shell.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'signed-in home opens guided editor and isolates account drafts',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: craftLightTheme,
          home: const CraftIosShell(uid: 'first'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Polish CV'), findsNothing);
      expect(find.text('Create cover letter'), findsNothing);
      await tester.tap(find.text('Start a CV'));
      await tester.pumpAndSettle();
      expect(find.text('STEP 1 OF 4'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Test Applicant',
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(
        (await CraftDraftStore.read(uid: 'first'))?.cv.fullName,
        'Test Applicant',
      );
      expect(await CraftDraftStore.read(uid: 'second'), isNull);
      expect(await CraftDraftStore.read(), isNull);
      await CraftDraftStore.clear('first');
      expect(await CraftDraftStore.read(uid: 'first'), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('My CVs has distinct cloud and draft actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: craftTheme,
        home: const CraftIosShell(uid: 'first', initialIndex: 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved CVs'), findsOneWidget);
    expect(find.text('No local draft'), findsOneWidget);
  });
}
