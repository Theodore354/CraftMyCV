import 'package:cv_helper_app/main_ios_preview.dart';
import 'package:cv_helper_app/models/craft_sample_cv.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('My CVs separates preview from continuing a draft', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await CraftDraftStore.write(const CraftDraft(cv: craftSampleCv, step: 1));
    await tester.pumpWidget(const CraftMyCVPreviewApp());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('My CVs'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ama Mensah · CV'), findsOneWidget);
    expect(find.text('Resume editing'), findsOneWidget);
    expect(find.text('Preview CV'), findsOneWidget);
    await tester.tap(find.text('Resume editing'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, skip: !const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW'));
}
