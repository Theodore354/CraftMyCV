import 'package:cv_helper_app/models/index.dart';
import 'package:cv_helper_app/screens/craft_pdf_screen.dart';
import 'package:cv_helper_app/screens/cv_form_screen.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:cv_helper_app/utils/craft_cv_review.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const clean = CvModel(
  id: 'fixture',
  fullName: 'Ama Fictional',
  email: 'ama@example.test',
  phone: '',
  location: '',
  workExperience: [],
  education: [],
  skills: [],
);
const role = WorkEntry(
  jobTitle: 'Event volunteer',
  company: 'Community Centre',
  start: 'March 2025',
  end: 'Feb 2025',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('does not penalise no formal work or optional contact fields', () {
    expect(reviewCraftCv(clean), isEmpty);
    expect(
      reviewCraftCv(
        clean.copyWith(fullName: ' ', email: 'invalid'),
      ).map((issue) => issue.target),
      [CraftReviewTarget.name, CraftReviewTarget.email],
    );
  });

  test(
    'flags reversed month and year but handles current, expected and year-only dates',
    () {
      final issues = reviewCraftCv(
        clean.copyWith(
          workExperience: [
            role,
            const WorkEntry(
              jobTitle: 'Volunteer',
              company: 'Group',
              start: '2025',
              end: 'Feb 2025',
              responsibilities: 'Helped at events',
            ),
            const WorkEntry(
              jobTitle: 'Intern',
              company: 'Test',
              start: '2024',
              end: 'Present',
              responsibilities: 'Processed forms',
            ),
          ],
          education: [
            const EducationEntry(
              degree: 'Example degree',
              institution: 'School',
              start: '2023',
              end: 'Expected May 2028',
            ),
            const EducationEntry(
              degree: 'Example course',
              institution: 'School',
              start: '2024',
              end: '2023',
            ),
          ],
        ),
      );
      expect(issues.map((i) => i.target), [
        CraftReviewTarget.experienceDates,
        CraftReviewTarget.experienceDetails,
        CraftReviewTarget.educationDates,
      ]);
      expect(issues.map((i) => i.index), [0, 0, 1]);
    },
  );

  Widget editor(CvModel cv, {double scale = 1}) => MaterialApp(
    theme: craftLightTheme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: CvFormScreen(
      localDraft: CraftDraft(cv: cv, step: 3),
      persistDraft: true,
    ),
  );

  // Match a real guest editor without introducing Firebase to widget tests.
  testWidgets('a contact suggestion opens the relevant field', (tester) async {
    await tester.pumpWidget(editor(clean.copyWith(email: 'invalid')));
    await tester.tap(find.text('Preview CV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check your email address'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byType(TextField).at(1))
          .focusNode
          ?.hasFocus,
      true,
    );
  });

  testWidgets('a missing description opens the matching role', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 830));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(editor(clean.copyWith(workExperience: [role])));
    await tester.tap(find.text('Preview CV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Describe what you did'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byWidgetPredicate(
              (w) =>
                  w is TextField &&
                  w.decoration?.labelText == 'Details (optional)',
            ),
          )
          .autofocus,
      true,
    );
  });

  testWidgets(
    'optional review opens PDF even with suggestions at larger text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 690));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        editor(clean.copyWith(workExperience: [role]), scale: 2),
      );
      await tester.tap(find.text('Preview CV'));
      await tester.pumpAndSettle();
      final reviewList = find.byKey(const ValueKey('craft-cv-review-list'));
      expect(reviewList, findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Check experience dates'),
        100,
        scrollable: find.descendant(
          of: reviewList,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(find.text('View PDF'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.byType(CraftPdfScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
