import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' as zip;
import 'package:xml/xml.dart';

const _wordPart = 'word/document.xml';
const _maxInputBytes = 8 * 1024 * 1024;
const _maxXmlBytes = 768 * 1024;
const _maxTextLength = 32000;
const _invalid = FormatException('Unsupported or unreadable Word document.');
const _tooLong = FormatException('Word document is too large to read.');
const _wordNamespaces = {
  'http://schemas.openxmlformats.org/wordprocessingml/2006/main',
  'http://purl.oclc.org/ooxml/wordprocessingml/main',
};

/// Only reads the main Word document part, without touching disk or resolving
/// relationships. Call from a worker isolate for untrusted user files.
String readDocxCv(Uint8List bytes) {
  if (bytes.length > _maxInputBytes) throw _tooLong;
  if (bytes.length < 22 || bytes[0] != 0x50 || bytes[1] != 0x4b) {
    throw _invalid;
  }
  try {
    return _readDocx(bytes);
  } on FormatException catch (error) {
    // Do not expose package errors containing snippets of private XML.
    if (identical(error, _tooLong)) throw _tooLong;
    throw _invalid;
  } catch (_) {
    throw _invalid;
  }
}

String _readDocx(Uint8List bytes) {
  final directory = zip.ZipDirectory()..read(zip.InputMemoryStream(bytes));
  if (directory.numberOfThisDisk != 0 ||
      directory.diskWithTheStartOfTheCentralDirectory != 0 ||
      directory.totalCentralDirectoryEntriesOnThisDisk !=
          directory.totalCentralDirectoryEntries ||
      directory.fileHeaders.length != directory.totalCentralDirectoryEntries ||
      directory.fileHeaders.length > 768 ||
      directory.centralDirectorySize <= 0 ||
      directory.centralDirectoryOffset < 30 ||
      directory.centralDirectoryOffset + directory.centralDirectorySize !=
          directory.filePosition) {
    throw _invalid;
  }

  final parts = directory.fileHeaders.where(
    (part) => part.filename == _wordPart,
  );
  if (parts.length != 1) throw _invalid;
  final part = parts.single;
  final local = part.file;
  if (local == null ||
      local.filename != _wordPart ||
      part.diskNumberStart != 0 ||
      (part.generalPurposeBitFlag & 0x2041) != 0 ||
      (local.flags & 0x2041) != 0 ||
      part.localHeaderOffset < 0 ||
      part.localHeaderOffset >= directory.centralDirectoryOffset ||
      part.compressedSize <= 0 ||
      part.uncompressedSize <= 0) {
    throw _invalid;
  }
  if (part.uncompressedSize > _maxXmlBytes ||
      part.compressedSize > _maxXmlBytes) {
    throw _tooLong;
  }

  final raw = local.getRawContent();
  if (raw.length != part.compressedSize ||
      part.localHeaderOffset +
              30 +
              _wordPart.length +
              (local.extraField?.length ?? 0) +
              raw.length >
          directory.centralDirectoryOffset) {
    throw _invalid;
  }
  final Uint8List xmlBytes;
  if (part.compressionMethod == 0 && !local.isCompressed) {
    xmlBytes = raw;
  } else if (part.compressionMethod == 8 &&
      local.compressionMethod == zip.CompressionType.deflate) {
    final output = _LimitedXmlSink(part.uncompressedSize);
    final input = ZLibDecoder(raw: true).startChunkedConversion(output);
    input.add(raw);
    input.close();
    xmlBytes = output.bytes.takeBytes();
  } else {
    throw _invalid;
  }
  if (xmlBytes.length != part.uncompressedSize ||
      zip.getCrc32(xmlBytes) != part.crc32) {
    throw _invalid;
  }
  final xml = utf8.decode(xmlBytes);
  // Word does not require a DTD and external content is never resolved.
  if (xml.contains('<!DOCTYPE') || xml.contains('<!ENTITY')) throw _invalid;

  final root = XmlDocument.parse(xml).rootElement;
  if (!_isWord(root, 'document')) throw _invalid;
  final bodies = root.childElements.where(
    (element) => _isWord(element, 'body'),
  );
  if (bodies.length != 1) throw _invalid;
  return _readBody(bodies.single);
}

bool _isWord(XmlElement e, String name) =>
    e.localName == name && _wordNamespaces.contains(e.namespaceUri);

String _readBody(XmlElement body) {
  final result = StringBuffer();
  void write(String value) {
    if (result.length + value.length > _maxTextLength) throw _tooLong;
    result.write(value);
  }

  // Walk iteratively and keep the original order of paragraphs, including
  // paragraphs inside tables. Ignore deleted revisions and field instructions.
  final stack = <(XmlNode, bool, int)>[(body, false, 0)];
  while (stack.isNotEmpty) {
    final (node, closing, depth) = stack.removeLast();
    if (depth > 128) throw _invalid;
    if (node is! XmlElement) continue;
    if (closing) {
      write('\n');
      continue;
    }
    final isWord = _wordNamespaces.contains(node.namespaceUri);
    if (isWord) {
      switch (node.localName) {
        case 'del':
        case 'moveFrom':
          continue;
        case 't':
          write(node.children.whereType<XmlText>().map((n) => n.value).join());
          continue;
        case 'br':
        case 'cr':
          write('\n');
          continue;
        case 'tab':
          write('\t');
          continue;
        case 'p':
          stack.add((node, true, depth));
      }
    }
    for (final child in node.children.reversed) {
      stack.add((child, false, depth + 1));
    }
  }
  return result.toString().trim();
}

class _LimitedXmlSink implements Sink<List<int>> {
  _LimitedXmlSink(this.limit);
  final int limit;
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> data) {
    if (data.length > limit - bytes.length) throw _tooLong;
    bytes.add(data);
  }

  @override
  void close() {}
}
