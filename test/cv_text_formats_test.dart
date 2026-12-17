import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cv_helper_app/services/cv_text_formats.dart';
import 'package:flutter_test/flutter_test.dart';

const _documentPart = 'word/document.xml';
const _wordNamespace =
    'http://schemas.openxmlformats.org/wordprocessingml/2006/main';

Uint8List _zipPart(String xml, {bool duplicate = false}) {
  final archive = Archive()
    ..addFile(ArchiveFile.string(_documentPart, xml))
    ..addFile(
      ArchiveFile.string('word/header1.xml', 'Never include this part.'),
    );
  if (duplicate) archive.addFile(ArchiveFile.string(_documentPart, xml));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Uint8List _word(String body) => _zipPart(
  '<?xml version="1.0" encoding="UTF-8"?>'
  '<cv:document xmlns:cv="$_wordNamespace"><cv:body>$body</cv:body></cv:document>',
);

int _centralPartOffset(ByteData data) {
  for (var i = 0; i <= data.lengthInBytes - 46; i++) {
    if (data.getUint32(i, Endian.little) == 0x02014b50) return i;
  }
  throw StateError('Missing central directory');
}

void main() {
  test(
    'reads Word paragraphs, table rows, line breaks and accents in order',
    () {
      final bytes = _word('''
      <cv:p><cv:r><cv:t>Résumé &amp; profile</cv:t><cv:br/><cv:t>Accra</cv:t></cv:r></cv:p>
      <cv:tbl>
        <cv:tr><cv:tc><cv:p><cv:r><cv:t>Role A</cv:t></cv:r></cv:p></cv:tc>
        <cv:tc><cv:p><cv:r><cv:t>2024</cv:t></cv:r></cv:p></cv:tc></cv:tr>
      </cv:tbl>
      <cv:p><cv:del><cv:r><cv:t>Old detail</cv:t></cv:r></cv:del>
        <cv:r><cv:t>As</cv:t></cv:r><cv:r><cv:t xml:space="preserve">sisted </cv:t><cv:tab/><cv:t>30 visitors</cv:t></cv:r>
      </cv:p>''');
      expect(
        readDocxCv(bytes),
        'Résumé & profile\nAccra\nRole A\n2024\nAssisted \t30 visitors',
      );
    },
  );

  test('recognizes text-free Word documents', () {
    expect(readDocxCv(_word('<cv:p><cv:r><cv:drawing/></cv:r></cv:p>')), '');
  });

  test('rejects wrong types, malformed XML and DTDs with a generic error', () {
    for (final bytes in [
      Uint8List.fromList(utf8.encode('Not actually a Word document')),
      _zipPart('<broken>Personal text must not reach errors'),
      _zipPart(
        '<!DOCTYPE cv:document [<!ENTITY leak SYSTEM "file:///private">]>'
        '<cv:document xmlns:cv="$_wordNamespace"><cv:body/></cv:document>',
      ),
    ]) {
      expect(
        () => readDocxCv(bytes),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Unsupported or unreadable Word document.',
          ),
        ),
      );
    }
  });

  test('rejects encrypted, truncated or inconsistent ZIP data', () {
    final good = _word('<cv:p><cv:r><cv:t>Sample role</cv:t></cv:r></cv:p>');
    final encrypted = Uint8List.fromList(good);
    final metadata = ByteData.sublistView(encrypted);
    final offset = _centralPartOffset(metadata) + 8;
    metadata.setUint16(
      offset,
      metadata.getUint16(offset, Endian.little) | 1,
      Endian.little,
    );
    final corrupt = Uint8List.fromList(good);
    final corruptMetadata = ByteData.sublistView(corrupt);
    corruptMetadata.setUint32(
      _centralPartOffset(corruptMetadata) + 16,
      0,
      Endian.little,
    );

    for (final bytes in [
      encrypted,
      corrupt,
      Uint8List.sublistView(good, 0, 51),
    ]) {
      expect(() => readDocxCv(bytes), throwsFormatException);
    }
  });

  test('applies extracted-text and expanded-XML limits even if size lies', () {
    final huge = _word('<cv:p><cv:r><cv:t>${'x' * 32001}</cv:t></cv:r></cv:p>');
    expect(() => readDocxCv(huge), throwsFormatException);
    final declaration = ByteData.sublistView(huge);
    declaration.setUint32(
      _centralPartOffset(declaration) + 24,
      256,
      Endian.little,
    );
    expect(() => readDocxCv(huge), throwsFormatException);
  });
}
