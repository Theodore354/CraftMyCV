import 'package:cv_helper_app/widgets/craft_launch_reveal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const overlay = ValueKey('craft-launch-overlay');

Widget app({bool reduceMotion = false}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: CraftLaunchReveal(child: child!),
  ),
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) =>
                  Scaffold(appBar: AppBar(), body: const Text('Second screen')),
            ),
          ),
          child: const Text('Start a CV'),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('launch reveals the live app once and does not block taps', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    expect(find.byKey(overlay), findsOneWidget);
    expect(find.text('Start a CV'), findsOneWidget);
    await tester.tap(find.text('Start a CV'));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 495));
    final stage = tester.widget<Opacity>(find.byKey(overlay));
    expect(stage.opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.byKey(overlay), findsNothing);
    expect(find.text('Second screen'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(overlay), findsNothing);
    expect(find.text('Start a CV'), findsOneWidget);
  });

  testWidgets('Reduce Motion shows the app immediately', (tester) async {
    await tester.pumpWidget(app(reduceMotion: true));
    expect(find.byKey(overlay), findsNothing);
    expect(find.text('Start a CV'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
