import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:cv_helper_app/widgets/craft_entry_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final education in [false, true]) {
    testWidgets(
      'sheet preserves ${education ? 'expected graduation' : 'a current role'}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 830));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        CraftEntryFields? result;
        await tester.pumpWidget(
          MaterialApp(
            theme: craftLightTheme,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async => result = await showCraftEntrySheet(
                      context,
                      education: education,
                      initial: const CraftEntryFields(
                        title: 'Example',
                        organization: 'Test organisation',
                        start: 'Jun 2024',
                        end: 'Jun 2025',
                      ),
                    ),
                    child: const Text('Open sheet'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open sheet'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        if (education) {
          await tester.ensureVisible(find.text('Expected graduation'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Expected graduation'));
          await tester.pumpAndSettle();
          expect(find.byType(CupertinoDatePicker), findsOneWidget);
          await tester.tap(find.text('Done'));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(find.text('Save changes'));
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        expect(result?.start, 'Jun 2024');
        expect(result?.end, education ? 'Expected Jun 2025' : 'Present');
      },
    );
  }
}
