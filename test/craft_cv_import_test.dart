import 'dart:io';

import 'package:cv_helper_app/screens/craft_ios_shell.dart';
import 'package:cv_helper_app/screens/cv_polisher_screen.dart';
import 'package:cv_helper_app/services/cv_document_import.dart';
import 'package:cv_helper_app/utils/imported_cv_review.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const example =
    'ama@example.com\nExperience\nAcheived an attendance target in 2024.';
const channel = MethodChannel('craftmycv/cv_import');

Future<void> tapVisible(WidgetTester tester, String label) async {
  final target = find.text(label);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      115,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'reads real UTF-8 text and leaves the original byte-for-byte intact',
    () async {
      final folder = await Directory.systemTemp.createTemp('cv-import-txt-');
      try {
        final file = await File('${folder.path}/cv.txt').writeAsString(example);
        final loaded = await readCvDocument(
          path: file.path,
          name: 'cv.txt',
          extension: 'TXT',
        );
        expect(loaded.text, example);
        expect(await file.readAsString(), example);
      } finally {
        await folder.delete(recursive: true);
      }
    },
  );

  test('uses the PDF reader output and gives a clear scan fallback', () async {
    final folder = await Directory.systemTemp.createTemp('cv-import-pdf-');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    try {
      final file = await File(
        '${folder.path}/cv.pdf',
      ).writeAsString('%PDF-1.7 fixture');
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'readPdf');
        expect(call.arguments, {'path': file.path});
        return example;
      });
      final loaded = await readCvDocument(
        path: file.path,
        name: 'cv.pdf',
        extension: 'pdf',
      );
      expect(loaded.text, example);
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'document_empty');
      });
      await expectLater(
        readCvDocument(path: file.path, name: 'cv.pdf', extension: 'pdf'),
        throwsA(
          isA<CvImportException>().having(
            (e) => e.message,
            'message',
            contains('scan'),
          ),
        ),
      );
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
      await folder.delete(recursive: true);
    }
  });

  test('flags backwards dates and doesn’t require formal work history', () {
    final report = checkImportedCv(
      'ama@example.com\nProjects\nVolunteer 2024 – 2022.',
    );
    expect(report.findings, hasLength(1));
    expect(report.findings.single, contains('backwards'));
    expect(report.edits, isEmpty);
  });

  testWidgets(
    'imports a document, checks it offline and applies only a chosen spelling edit',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PolishCVScreen(
            allowAi: false,
            importCv: () async =>
                const ImportedCv(name: 'Ama-example.docx', text: example),
          ),
        ),
      );
      await tapVisible(tester, 'Choose CV file');
      expect(find.text('Ama-example.docx'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        example,
      );
      await tapVisible(tester, 'Check CV on this device');
      await tapVisible(tester, 'Review spelling edits (1)');
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      await tapVisible(tester, 'Apply Accepted Changes');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        example,
      );
      await tapVisible(tester, 'Review spelling edits (1)');
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tapVisible(tester, 'Apply Accepted Changes');
      final edited = tester
          .widget<TextField>(find.byType(TextField))
          .controller!
          .text;
      expect(edited, contains('Achieved an attendance target in 2024.'));
      expect(edited, contains('ama@example.com'));
      expect(find.text('Review text to send'), findsNothing);
    },
  );

  testWidgets('a guest can discover CV import from Home', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: CraftIosShell()));
    await tester.pumpAndSettle();
    await tapVisible(tester, 'Import & review a CV');
    expect(find.text('Choose CV file'), findsOneWidget);
    expect(find.text('Review text to send'), findsNothing);
  });

  testWidgets('cancelled replacement leaves text intact', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PolishCVScreen(
          allowAi: false,
          importCv: () async => const ImportedCv(
            name: 'Different.txt',
            text: 'Different CV text.',
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), example);
    await tester.pumpAndSettle();
    await tapVisible(tester, 'Choose CV file');
    await tapVisible(tester, 'Keep current text');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      example,
    );
  });
}
