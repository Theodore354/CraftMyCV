import 'package:cv_helper_app/main.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('app can open and save a local CV without Firebase', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const CvHelperApp(accountServiceAvailable: false));
    await tester.pumpAndSettle();

    expect(find.text('Sign-in is unavailable'), findsOneWidget);
    expect(find.text('Login'), findsNothing);
    await tester.tap(find.text('Continue without an account'));
    await tester.pumpAndSettle();
    expect(find.text('Polish CV'), findsNothing);
    expect(find.text('Create cover letter'), findsNothing);

    await tester.tap(find.text('Start a CV'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Offline Applicant',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect((await CraftDraftStore.read())?.cv.fullName, 'Offline Applicant');
  });
}
