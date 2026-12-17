import 'dart:async';

import 'package:cv_helper_app/widgets/craft_launch_reveal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const overlay = ValueKey('craft-launch-overlay');
const logo = ValueKey('craft-launch-logo');

Widget app({
  bool reduceMotion = false,
  Future<void>? firstFrameReady,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: CraftLaunchReveal(child: child!, firstFrameReady: firstFrameReady),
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
  testWidgets('full-size logo is present in frame one and visibly wobbles', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    expect(tester.getSize(find.byKey(logo)), const Size.square(160));
    final start = tester.widget<Transform>(find.byKey(logo)).transform;
    await tester.pump(const Duration(milliseconds: 265));
    final left = tester.widget<Transform>(find.byKey(logo)).transform;
    await tester.pump(const Duration(milliseconds: 185));
    final right = tester.widget<Transform>(find.byKey(logo)).transform;
    expect(start.entry(1, 0), 0);
    expect(left.entry(1, 0), lessThan(-.1));
    expect(right.entry(1, 0), greaterThan(.1));
    expect(tester.widget<Opacity>(find.byKey(overlay)).opacity, 1);
    await tester.pumpAndSettle();
    expect(find.byKey(logo), findsNothing);
  });

  testWidgets('holds the logo still until the first app frame is drawn', (
    tester,
  ) async {
    final ready = Completer<void>();
    await tester.pumpWidget(app(firstFrameReady: ready.future));
    await tester.pump(const Duration(seconds: 2));
    final still = tester.widget<Transform>(find.byKey(logo)).transform;
    expect(still.entry(1, 0), 0);
    ready.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 265));
    final moving = tester.widget<Transform>(find.byKey(logo)).transform;
    expect(moving.entry(1, 0), lessThan(-.1));
    await tester.pumpAndSettle();
    expect(find.byKey(logo), findsNothing);
  });

  testWidgets('launch reveals the live app once and does not block taps', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    expect(find.byKey(overlay), findsOneWidget);
    expect(find.text('Start a CV'), findsOneWidget);
    await tester.tap(find.text('Start a CV'));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 965));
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
