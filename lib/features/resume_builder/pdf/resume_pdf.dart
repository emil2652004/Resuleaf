import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../resume_model.dart';

part 'resume_pdf_content.dart';
part 'template_minimal.dart';
part 'template_modern.dart';
part 'template_professional.dart';

/// Fonts bundled with the app, so PDFs work offline.
///
/// They cover Latin, Greek and Cyrillic text and symbols such as ₹ and •.
class ResumeFonts {
  const ResumeFonts({required this.regular, required this.bold});

  final pw.Font regular, bold;

  static Future<ResumeFonts>? _loaded;

  static Future<ResumeFonts> load() => _loaded ??= _load();

  static Future<ResumeFonts> _load() async => ResumeFonts(
    regular: pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    ),
    bold: pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Bold.ttf')),
  );
}

/// Lays out [resume] with the template at [templateIndex] in
/// [resumeTemplates].
pw.Document composeResumePdf(
  ResumeData resume,
  int templateIndex,
  ResumeFonts fonts,
) {
  final content = _Content(resume);
  final theme = pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold);
  final document = pw.Document(title: resume.title);
  document.addPage(switch (templateIndex) {
    1 => _modern(content, theme),
    2 => _minimal(content, theme),
    _ => _professional(content, theme),
  });
  return document;
}
