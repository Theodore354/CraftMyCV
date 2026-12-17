import 'package:cv_helper_app/models/index.dart';
import 'package:cv_helper_app/screens/cv_polisher_screen.dart';
import 'package:cv_helper_app/services/ai_service.dart';
import 'package:cv_helper_app/utils/ai_cv_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const original = 'Helped plan community events.';
const revised = 'Helped organize community events.';
const suggestion = ChangeSuggestion(
  id: 'wording',
  scope: 'Experience',
  before: original,
  after: revised,
  rationale: 'Use clearer wording.',
);

void main() {
  test('a structured CV sends body text without its contact details', () {
    const cv = CvModel(
      fullName: 'Ama Example',
      email: 'ama@example.com',
      phone: '+233 555 123 456',
      location: 'Accra, Ghana',
      workExperience: [],
      education: [],
      skills: ['Event coordination', 'Email ama@example.com', 'Ama Example'],
    );
    final text = aiBodyFromCv(cv);
    expect(text, contains('Event coordination'));
    for (final secret in [cv.fullName, cv.email, cv.phone, cv.location]) {
      expect(text, isNot(contains(secret)));
    }
    expect(redactAiContacts('Worked 2021 - 2024.'), 'Worked 2021 - 2024.');
  });

  test('requires a unique source excerpt and removes invented numbers', () {
    const metrics = ChangeSuggestion(
      id: 'numbers',
      scope: 'Experience',
      before: original,
      after: 'Helped plan 30 community events.',
      rationale: 'Example',
    );
    expect(groundedAiSuggestions(original, [metrics]), isEmpty);
    expect(
      groundedAiSuggestions('$original\n$original', [suggestion]),
      isEmpty,
    );
    final result = groundedAiSuggestions(original, [suggestion]).single;
    expect(result.accepted, isFalse);
    expect(applyReviewedAiSuggestions(original, [result]), original);
    expect(
      applyReviewedAiSuggestions(original, [result.copyWith(accepted: true)]),
      revised,
    );
  });

  testWidgets('shows exactly what goes out and changes only opted-in edits', (
    tester,
  ) async {
    String? submitted;
    await tester.pumpWidget(
      MaterialApp(
        home: PolishCVScreen(
          request: (text) async {
            submitted = text;
            return [suggestion];
          },
        ),
      ),
    );
    expect(find.textContaining('Upload'), findsNothing);
    await tester.enterText(
      find.byType(TextField),
      'Email: ama@example.com\n$original',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Review text to send'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review text to send'));
    await tester.pumpAndSettle();
    expect(submitted, isNull);
    expect(find.text('Review what you’re sending'), findsOneWidget);
    expect(find.text(original), findsOneWidget);
    await tester.tap(find.text('Get suggestions'));
    await tester.pumpAndSettle();
    expect(submitted, original);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.text(revised), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.tap(find.text('Apply Accepted Changes'));
    await tester.pumpAndSettle();
    expect(find.text('Reviewed CV text'), findsOneWidget);
    expect(find.textContaining(revised), findsOneWidget);
    expect(find.textContaining('ama@example.com'), findsOneWidget);
  });

  test('normal local build leaves remote AI off', () {
    expect(AiService.polishAvailable, isFalse);
    expect(AiService.coverLetterAvailable, isFalse);
  });
}
