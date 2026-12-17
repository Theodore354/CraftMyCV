import '../models/change_suggestion.dart';

class ImportedCvReview {
  const ImportedCvReview(this.findings, this.edits);
  final List<String> findings;
  final List<ChangeSuggestion> edits;
}

final _contact = RegExp(r'[\w.+%\-]+@[\w.\-]+\.[a-zA-Z]{2,}');
final _section = RegExp(
  r'^(work(\s+experience|\s+history)?|employment(\s+history)?|experience|education|qualifications|skills|certifications|projects|volunteering)\s*:?\s*$',
  caseSensitive: false,
);
final _dates = RegExp(r'\b((?:19|20)\d{2})\s*[–—-]\s*((?:19|20)\d{2})\b');
final _misspelling = RegExp(
  r'\b(?:responsibilites|experiance|managment|acheived|sucessful|recieved)\b',
  caseSensitive: false,
);
const _corrections = {
  'responsibilites': 'responsibilities',
  'experiance': 'experience',
  'managment': 'management',
  'acheived': 'achieved',
  'sucessful': 'successful',
  'recieved': 'received',
};

ImportedCvReview checkImportedCv(String text) {
  final lines = text.split('\n').map((line) => line.trim()).toList();
  final findings = <String>[
    if (!_contact.hasMatch(text))
      'Check your contact details. No email address was detected in the selected text.',
    if (!lines.any(_section.hasMatch))
      'Check your section headings. Clear labels like Experience, Projects or Skills help readers scan your CV.',
    if (lines.any((line) => line.split(RegExp(r'\s+')).length >= 70))
      'Consider splitting long paragraphs into shorter bullets.',
    if (_dates
        .allMatches(text)
        .any((match) => int.parse(match[1]!) > int.parse(match[2]!)))
      'Check your dates. At least one year range appears to run backwards.',
    if (text.contains('\uFFFD'))
      'Some characters didn’t read cleanly. Compare this text with your original document.',
  ];
  final edits = <ChangeSuggestion>[];
  final seen = <String>{};
  for (final line in lines) {
    if (edits.length >= 10) break;
    if (line.length < 4 || line.length > 300 || !seen.add(line)) continue;
    if (line.contains('@') || line.contains('://')) continue;
    final polished = line.replaceAllMapped(_misspelling, (match) {
      final original = match[0]!;
      final correction = _corrections[original.toLowerCase()]!;
      if (original == original.toUpperCase()) return correction.toUpperCase();
      if (original[0] == original[0].toUpperCase()) {
        return correction[0].toUpperCase() + correction.substring(1);
      }
      return correction;
    });
    if (polished == line) continue;
    final offset = text.indexOf(line);
    if (offset < 0 || text.indexOf(line, offset + 1) >= 0) continue;
    edits.add(
      ChangeSuggestion(
        id: 'local-${edits.length}',
        scope: 'Spelling',
        before: line,
        after: polished,
        rationale: 'Fix a common spelling error. Check names before applying.',
        accepted: false,
      ),
    );
  }
  return ImportedCvReview(findings, edits);
}
