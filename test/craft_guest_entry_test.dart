import 'package:cv_helper_app/screens/login_screen.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'guest skips sign-in and can return to it from the account menu',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: craftLightTheme, home: const LoginScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue without an account'));
      await tester.pumpAndSettle();
      expect(find.text('Start a CV'), findsOneWidget);
      expect(find.text('Polish CV'), findsNothing);
      expect(find.text('Create cover letter'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Continue without an account'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
    },
  );

  testWidgets('guest CV reopens after leaving the workspace', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: craftLightTheme, home: const LoginScreen()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue without an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a CV'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Guest Applicant');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect((await CraftDraftStore.read())?.cv.fullName, 'Guest Applicant');
    expect(await CraftDraftStore.read(uid: 'signed-in-user'), isNull);

    // Recreate the application with the same device-local store.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(theme: craftLightTheme, home: const LoginScreen()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue without an account'));
    await tester.pumpAndSettle();
    expect(find.text('Pick up where you left off'), findsOneWidget);
    expect(find.text('Start a CV'), findsNothing);
    expect(find.text('See an example'), findsOneWidget);
    await tester.tap(find.text('Resume draft'));
    await tester.pumpAndSettle();
    expect(find.text('Guest Applicant'), findsOneWidget);
  });
}
