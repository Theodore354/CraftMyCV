import 'package:cv_helper_app/models/craft_sample_cv.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:cv_helper_app/widgets/craft_editor_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'can collapse and reopen the editor panel (reduce motion: $reduced)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: craftLightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: child!,
            ),
            home: const Scaffold(
              body: CraftEditorPanel(
                title: 'Experience entries',
                itemCount: 1,
                child: Text('Test entry'),
              ),
            ),
          ),
        );
        expect(find.text('Test entry'), findsOneWidget);
        await tester.tap(find.text('Experience entries'));
        await tester.pumpAndSettle();
        expect(find.text('Test entry'), findsNothing);
        await tester.tap(find.text('Experience entries'));
        await tester.pumpAndSettle();
        expect(find.text('Test entry'), findsOneWidget);
      },
    );
  }

  test('reports a confirmed write only when the draft changes', () async {
    SharedPreferences.setMockInitialValues({});
    const draft = CraftDraft(cv: craftSampleCv, step: 1);
    expect(await CraftDraftStore.write(draft), isTrue);
    expect(await CraftDraftStore.write(draft), isFalse);
    expect((await CraftDraftStore.read())?.step, 1);
  });
}
