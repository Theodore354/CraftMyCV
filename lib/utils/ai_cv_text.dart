import '../models/change_suggestion.dart';
import '../models/cv_model.dart';
import 'cv_text_formatter.dart';

final _email = RegExp(r'[\w.+%\-]+@[\w.\-]+\.[a-zA-Z]{2,}');
final _phone = RegExp(r'(?<!\d)\+?\d(?:[\s().\-]*\d){6,}(?!\d)');
final _personalLine = RegExp(
  r'^\s*(full name|name|email|e-mail|phone|mobile|telephone|address|location)\s*:',
  caseSensitive: false,
);

String redactAiContacts(String text, {CvModel? cv}) {
  var cleaned = text
      .split('\n')
      .where((line) => !_personalLine.hasMatch(line))
      .join('\n');
  if (cv != null) {
    for (final value in [cv.fullName, cv.email, cv.phone, cv.location]) {
      final phrase = value.trim();
      if (phrase.length > 2) {
        cleaned = cleaned.replaceAll(
          RegExp(RegExp.escape(phrase), caseSensitive: false),
          '[redacted]',
        );
      }
    }
  }
  return cleaned.replaceAll(_email, '[redacted]').replaceAllMapped(_phone, (
    match,
  ) {
    final raw = match[0]!;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    // Preserve ordinary year ranges, e.g. 2021 - 2024.
    return RegExp(r'^\d{4}\s*-\s*\d{4}$').hasMatch(raw.trim()) ||
            digits.length < 7
        ? raw
        : '[redacted]';
  }).trim();
}

String aiBodyFromCv(CvModel cv) => redactAiContacts(
  cvToPlainText(cv.copyWith(fullName: '', email: '', phone: '', location: '')),
  cv: cv,
);

typedef _Edit = ({int offset, int end, ChangeSuggestion suggestion});

List<_Edit> _resolveEdits(String input, Iterable<ChangeSuggestion> proposals) {
  final edits = <_Edit>[];
  final numbers = RegExp(r'\d+');
  String numericTokens(String text) =>
      numbers.allMatches(text).map((match) => match[0]).join('|');
  for (final suggestion in proposals) {
    final before = suggestion.before.trim();
    final after = suggestion.after.trim();
    if (before.isEmpty ||
        after.isEmpty ||
        before == after ||
        before.contains('[redacted]') ||
        after.contains('[redacted]') ||
        _email.hasMatch(after) ||
        numericTokens(before) != numericTokens(after)) {
      continue;
    }
    final offset = input.indexOf(before);
    if (offset < 0 || input.indexOf(before, offset + 1) >= 0) continue;
    final end = offset + before.length;
    if (edits.any((edit) => offset < edit.end && end > edit.offset)) continue;
    edits.add((offset: offset, end: end, suggestion: suggestion));
  }
  return edits;
}

List<ChangeSuggestion> groundedAiSuggestions(
  String input,
  Iterable<ChangeSuggestion> proposals,
) => _resolveEdits(input, proposals).map((edit) {
  final s = edit.suggestion;
  return s.copyWith(accepted: false);
}).toList();

String applyReviewedAiSuggestions(
  String input,
  Iterable<ChangeSuggestion> accepted,
) {
  final edits = _resolveEdits(input, accepted.where((s) => s.accepted))
    ..sort((a, b) => b.offset.compareTo(a.offset));
  return edits.fold(
    input,
    (result, edit) => result.replaceRange(
      edit.offset,
      edit.end,
      edit.suggestion.after.trim(),
    ),
  );
}
