import 'package:cv_helper_app/screens/cv_form_screen.dart';
import 'package:cv_helper_app/utils/cv_bullets.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('typed bullets are normalized without changing the wording', () {
    expect(
      splitCvBullets(
        '• Coached team\n- Kept notes\n2) Filed reports\n2024 results',
      ),
      ['Coached team', 'Kept notes', 'Filed reports', '2024 results'],
    );
  });

  for (final config in [(320.0, 2.0), (390.0, 1.0)]) {
    testWidgets('editor keeps fields usable with keyboard at ${config.$1}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(Size(config.$1, 790));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: craftLightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(config.$2),
              viewInsets: const EdgeInsets.only(bottom: 290),
            ),
            child: child!,
          ),
          home: const CvFormScreen(persistDraft: true),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(4));
      expect(
        tester.getTopLeft(fields.at(1)).dy -
            tester.getBottomLeft(fields.at(0)).dy,
        greaterThanOrEqualTo(12),
      );
      expect(find.text('First CV tip'), findsNothing);
      await tester.ensureVisible(fields.last);
      await tester.pumpAndSettle();
      expect(find.text('Continue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
