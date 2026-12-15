import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final config in [(320.0, 2.0), (390.0, 1.0), (820.0, 1.0)]) {
    testWidgets(
      'actions fit at width ${config.$1} and text scale ${config.$2}',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(config.$1, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: craftTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: Scaffold(
              bottomNavigationBar: CraftBottomBar(
                primary: FilledButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Save PDF'),
                ),
                secondary: TextButton(
                  onPressed: () {},
                  child: const Text('Edit details'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.widgetWithText(FilledButton, 'Save PDF')).height,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester
              .getSize(find.widgetWithText(TextButton, 'Edit details'))
              .height,
          greaterThanOrEqualTo(48),
        );
      },
    );
  }
}
