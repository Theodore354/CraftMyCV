import 'dart:convert';
import 'dart:io';

import 'package:cv_helper_app/screens/cv_form_screen.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:cv_helper_app/services/pdf_service.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:cv_helper_app/widgets/craft_experience_guide.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('composes only the supplied details and omits absent results', () {
    expect(
      composeExperienceBullet(
        action: '•  Organised event sign-in.',
        tools: 'Excel',
        result: 'Checked in 18 attendees.',
      ),
      'Organised event sign-in (using Excel). Checked in 18 attendees.',
    );
    expect(
      composeExperienceBullet(action: 'Built a budget tracker'),
      'Built a budget tracker.',
    );
    expect(composeExperienceBullet(action: ' - '), isEmpty);
  });

  for (final reduceMotion in [false, true]) {
    testWidgets('guide respects Reduce Motion: $reduceMotion', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 830));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: craftLightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showCraftExperienceGuide(context),
                  child: const Text('Open guide'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open guide'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volunteering'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('What did you do?')),
        'Helped organise check-in',
      );
      final stage = find.byKey(const ValueKey('craft-experience-stage-fade'));
      expect(tester.widget<FadeTransition>(stage).opacity.value, 1);
      await tester.tap(find.text('Preview bullet'));
      await tester.pump();
      expect(find.text('Review your bullet'), findsOneWidget);
      final opacity = tester.widget<FadeTransition>(stage).opacity;
      if (reduceMotion) {
        expect(opacity.value, 1);
      } else {
        expect(opacity.value, lessThan(1));
        await tester.pump(const Duration(milliseconds: 85));
        expect(opacity.value, inExclusiveRange(0, 1));
      }
      await tester.pumpAndSettle();
      expect(opacity.value, 1);
      await tester.tap(find.text('Back to answers'));
      await tester.pumpAndSettle();
      expect(find.text('Helped organise check-in'), findsOneWidget);
    });
  }

  testWidgets('guide edits, saves, reopens and exports the accepted bullet', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 830));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    const accepted = 'Designed the check-in sheet for 18 attendees.';
    Widget launcher() => MaterialApp(
      theme: craftLightTheme,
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
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> enter(Finder finder, String text) async {
      await tester.ensureVisible(finder);
      await tester.enterText(finder, text);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(launcher());
    await tap(find.text('Open editor'));
    await enter(find.byType(TextFormField).at(0), 'Ama Fictional');
    await enter(find.byType(TextFormField).at(1), 'ama@example.test');
    await tap(find.text('Continue'));
    await tap(find.text('No work experience yet?'));
    await tap(find.text('Volunteering'));
    await tap(find.text('Preview bullet'));
    expect(find.text('Enter a short description.'), findsOneWidget);
    await enter(
      find.byKey(const ValueKey('What did you do?')),
      'Organised event sign-in',
    );
    await enter(
      find.byKey(const ValueKey('What was the result? (optional)')),
      'Checked in 18 attendees',
    );
    await tap(find.text('Preview bullet'));
    expect(
      find.text('Organised event sign-in. Checked in 18 attendees.'),
      findsOneWidget,
    );
    await enter(find.byKey(const ValueKey('CV bullet')), accepted);
    await tap(find.text('Use this bullet'));
    final fields = find.byType(TextFormField);
    await enter(fields.at(0), 'Event volunteer');
    await enter(fields.at(1), 'Community Centre');
    await tap(find.text('Start date'));
    await tap(find.widgetWithText(CupertinoButton, 'Done'));
    await tap(find.byType(CupertinoSwitch));
    await tap(find.widgetWithText(CupertinoButton, 'Add experience'));
    expect(find.text('Event volunteer — Community Centre'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final draft = await CraftDraftStore.read();
    final experience = draft!.cv.workExperience.single;
    expect(experience.responsibilities, accepted);
    expect(experience.end, 'Present');
    expect(draft.step, 1);
    await tester.pumpWidget(launcher());
    await tap(find.text('Open editor'));
    expect(find.text('Event volunteer — Community Centre'), findsOneWidget);

    await tester.runAsync(() async {
      final pdf = await PdfService.generatePdfFromCv(
        draft.cv,
        templateId: 'default',
      );
      expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
      const out = String.fromEnvironment('CRAFT_GUIDE_TEST_PDF');
      if (out.isNotEmpty) await File(out).writeAsBytes(pdf);
    });
  });
}
