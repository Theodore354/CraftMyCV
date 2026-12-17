import '../models/index.dart';
import 'cv_bullets.dart';

enum CraftReviewTarget {
  name,
  email,
  experienceDetails,
  experienceDates,
  educationDates,
}

class CraftReviewIssue {
  const CraftReviewIssue(this.target, this.title, this.detail, {this.index});

  final CraftReviewTarget target;
  final String title;
  final String detail;
  final int? index;
}

bool isCraftContactEmail(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());

/// The CV accepts both month/year and year-only dates. Don't infer an
/// ordering within a year if either date is missing its month.
({int year, int? month})? _parseDate(String value) {
  final cleaned = value.toLowerCase().trim().replaceFirst(
    RegExp(r'^expected\s+'),
    '',
  );
  final match = RegExp(r'^(?:([a-z]+)\.?\s+)?([0-9]{4})$').firstMatch(cleaned);
  if (match == null) return null;
  const months = [
    'january',
    'february',
    'march',
    'april',
    'may',
    'june',
    'july',
    'august',
    'september',
    'october',
    'november',
    'december',
  ];
  final rawMonth = match.group(1);
  final month = rawMonth == null
      ? -1
      : months.indexWhere(
          (name) => name == rawMonth || name.substring(0, 3) == rawMonth,
        );
  final year = int.parse(match.group(2)!);
  if (year == 0 || (rawMonth != null && month < 0)) return null;
  return (year: year, month: month < 0 ? null : month + 1);
}

bool _needsDateReview(String startText, String endText) {
  final start = _parseDate(startText);
  if (start == null) return true;
  final endLabel = endText.trim().toLowerCase();
  if (endLabel == 'present' || endLabel == 'current') return false;
  final end = _parseDate(endText);
  if (end == null) return true;
  if (end.year != start.year) return end.year < start.year;
  final startMonth = start.month;
  final endMonth = end.month;
  return startMonth != null && endMonth != null && endMonth < startMonth;
}

List<CraftReviewIssue> reviewCraftCv(CvModel cv) {
  final issues = <CraftReviewIssue>[
    if (cv.fullName.trim().isEmpty)
      const CraftReviewIssue(
        CraftReviewTarget.name,
        'Add your name',
        'Use the name you want employers to see.',
      ),
    if (!isCraftContactEmail(cv.email))
      CraftReviewIssue(
        CraftReviewTarget.email,
        cv.email.trim().isEmpty
            ? 'Add a contact email'
            : 'Check your email address',
        'Use an email address you check regularly.',
      ),
  ];
  for (var i = 0; i < cv.workExperience.length; i++) {
    final entry = cv.workExperience[i];
    final label = entry.jobTitle.trim().isEmpty
        ? 'Experience ${i + 1}'
        : entry.jobTitle.trim();
    if (_needsDateReview(entry.start, entry.end)) {
      issues.add(
        CraftReviewIssue(
          CraftReviewTarget.experienceDates,
          'Check experience dates',
          label,
          index: i,
        ),
      );
    }
    if (splitCvBullets(entry.responsibilities ?? '').isEmpty) {
      issues.add(
        CraftReviewIssue(
          CraftReviewTarget.experienceDetails,
          'Describe what you did',
          label,
          index: i,
        ),
      );
    }
  }
  for (var i = 0; i < cv.education.length; i++) {
    final entry = cv.education[i];
    if (_needsDateReview(entry.start, entry.end)) {
      issues.add(
        CraftReviewIssue(
          CraftReviewTarget.educationDates,
          'Check education dates',
          entry.degree.trim().isEmpty
              ? 'Education ${i + 1}'
              : entry.degree.trim(),
          index: i,
        ),
      );
    }
  }
  return issues;
}
