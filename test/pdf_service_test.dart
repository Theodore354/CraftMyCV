import 'dart:convert';

import 'package:cv_helper_app/models/cv_model.dart';
import 'package:cv_helper_app/services/pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const cv = CvModel(
    id: 'sample',
    fullName: 'Zoë Ɔfori',
    email: 'sample@example.test',
    phone: '',
    location: 'Accra',
    workExperience: [],
    education: [],
    skills: ['Project planning', 'Budgeting • Reporting'],
  );

  for (final template in ['default', 'modern_cv', 'minimal_cv']) {
    test('exports a PDF using the $template template', () async {
      final bytes = await PdfService.generatePdfFromCv(
        cv,
        templateId: template,
      );

      expect(bytes.length, greaterThan(500));
      expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
    });
  }
}
