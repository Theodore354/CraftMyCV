import 'dart:convert';

import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:cv_helper_app/widgets/craft_template_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j9ioAAAAASUVORK5CYII=',
  );
  for (final reduceMotion in [false, true]) {
    testWidgets(
      'selects and confirms a template, Reduce Motion: $reduceMotion',
      (tester) async {
        String? selected;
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
                  child: FilledButton(
                    onPressed: () async => selected = await pickCraftTemplate(
                      context,
                      selected: 'default',
                      thumbnail: (_) async => png,
                    ),
                    child: const Text('Open chooser'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open chooser'));
        await tester.pumpAndSettle();
        expect(find.text('Use Classic'), findsOneWidget);
        await tester.tap(find.text('Modern'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use Modern'));
        await tester.pumpAndSettle();
        expect(selected, 'modern_cv');
      },
    );
  }
}
