import 'package:cv_helper_app/main_ios_preview.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('iPhone Home and tabs work in ${brightness.name}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(const CraftMyCVPreviewApp());
      await tester.pumpAndSettle();
      expect(find.text('Build your first CV'), findsOneWidget);
      expect(find.text('Start a CV'), findsOneWidget);
      expect(find.text('See an example'), findsOneWidget);
      expect(find.text('0%'), findsNothing);
      final shell = tester.element(find.byType(CupertinoTabBar));
      expect(CupertinoTheme.brightnessOf(shell), brightness);
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoTabBar),
          matching: find.text('My CVs'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No CVs yet'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoTabBar),
          matching: find.text('Templates'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Preview Classic'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Next template'));
      await tester.pumpAndSettle();
      expect(find.text('Preview Modern'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
