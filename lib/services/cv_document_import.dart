import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'cv_text_formats.dart';

const maxCvDocumentBytes = 8 * 1024 * 1024;
const maxImportedCvText = 32000;

typedef ImportCv = Future<ImportedCv?> Function();

class ImportedCv {
  const ImportedCv({required this.name, required this.text});
  final String name;
  final String text;
}

class CvImportException implements Exception {
  const CvImportException(this.message);
  final String message;
}

const _channel = MethodChannel('craftmycv/cv_import');

Future<ImportedCv?> pickCvDocument() async {
  final selected = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'docx', 'txt'],
    withData: false,
    allowMultiple: false,
  );
  if (selected == null) return null;
  final file = selected.files.single;
  if (file.path == null) {
    throw const CvImportException(
      'Download a copy of this file to your device, or paste its text.',
    );
  }
  if (file.size > maxCvDocumentBytes) {
    throw const CvImportException('Choose a file up to 8 MB.');
  }
  return readCvDocument(
    path: file.path!,
    name: file.name,
    extension: file.extension ?? '',
  );
}

Future<ImportedCv> readCvDocument({
  required String path,
  required String name,
  required String extension,
}) async {
  final kind = extension.toLowerCase();
  if (!const {'pdf', 'docx', 'txt'}.contains(kind)) {
    throw const CvImportException('Choose a PDF, Word (.docx), or text file.');
  }
  try {
    if (await File(path).length() > maxCvDocumentBytes) {
      throw const CvImportException('Choose a file up to 8 MB.');
    }
    final extracted = kind == 'pdf'
        ? await _channel.invokeMethod<String>('readPdf', {'path': path})
        : await compute(_readLocalDocument, (path: path, kind: kind));
    final text = (extracted ?? '')
        .replaceAll(RegExp(r'\r\n?'), '\n')
        .replaceAll(RegExp(r'[\x00-\x08\x0b-\x0c\x0e-\x1f\x7f]'), '')
        .trim();
    if (text.length > maxImportedCvText) {
      throw const CvImportException(
        'This CV has too much text. Paste just the sections you want to review.',
      );
    }
    if (text.length < 8) {
      throw CvImportException(
        kind == 'pdf'
            ? 'No selectable text was found. If this is a scan, try the Word version or paste the text.'
            : 'No CV text was found. Try another file or paste the text.',
      );
    }
    return ImportedCv(name: name, text: text);
  } on MissingPluginException {
    throw const CvImportException(
      'PDF reading isn’t available here. Choose a Word file or paste the text.',
    );
  } on PlatformException catch (error) {
    throw CvImportException(switch (error.code) {
      'document_empty' =>
        'No selectable text was found. If this is a scan, try the Word version or paste the text.',
      'document_locked' =>
        'This PDF is password-protected. Use an unlocked copy or paste the text.',
      'document_too_long' =>
        'This PDF is too long to review. Try up to 20 pages or paste the sections you want checked.',
      'document_unsupported' =>
        'PDF reading isn’t available on this version. Choose a Word file or paste the text.',
      _ => 'This PDF couldn’t be read. Try a different file or paste the text.',
    });
  } on FormatException {
    throw CvImportException(
      kind == 'docx'
          ? 'This Word file couldn’t be read. Try a smaller, unlocked .docx file or paste the text.'
          : 'This text file couldn’t be read. Save it as UTF-8 or paste the text.',
    );
  } on FileSystemException {
    throw const CvImportException(
      'This file couldn’t be opened. Download a copy and try again, or paste the text.',
    );
  }
}

Future<String> _readLocalDocument(({String path, String kind}) args) async {
  final chunks = BytesBuilder(copy: false);
  await for (final chunk in File(
    args.path,
  ).openRead(0, maxCvDocumentBytes + 1)) {
    if (chunks.length + chunk.length > maxCvDocumentBytes) {
      throw const FormatException('Document exceeds byte limit.');
    }
    chunks.add(chunk);
  }
  final bytes = chunks.takeBytes();
  if (args.kind == 'docx') return readDocxCv(bytes);
  return utf8.decode(bytes);
}
