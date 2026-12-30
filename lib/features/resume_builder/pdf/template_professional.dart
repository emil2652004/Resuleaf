part of 'resume_pdf.dart';

/// Classic single column: centred header and ruled section headings.
pw.Page _professional(_Content c, pw.ThemeData theme) {
  const accent = PdfColors.indigo800;

  List<pw.Widget> section(
    String title,
    List<pw.Widget> children, [
    double space = _textSpace,
  ]) => [
    pw.NewPage(freeSpace: space),
    pw.SizedBox(height: 14),
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(bottom: 4),
      margin: const pw.EdgeInsets.only(bottom: 9),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: accent, width: 0.8)),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: accent,
          letterSpacing: 1,
        ),
      ),
    ),
    ...children,
  ];

  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(48, 44, 48, 36),
    theme: theme,
    maxPages: _maxPages,
    footer: _footer,
    build: (context) => [
      pw.Container(
        width: double.infinity,
        child: pw.Column(
          children: [
            pw.Text(
              c.name,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 26,
                fontWeight: pw.FontWeight.bold,
                color: accent,
              ),
            ),
            if (c.contacts.isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Text(
                c.contacts.join('   |   '),
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ],
            pw.SizedBox(height: 10),
            pw.Divider(color: accent, thickness: 2, height: 2),
          ],
        ),
      ),
      if (c.summary.isNotEmpty)
        ...section('PROFESSIONAL SUMMARY', _paragraphs(c.summary)),
      if (c.experience.isNotEmpty)
        ...section(
          'WORK EXPERIENCE',
          _entries(c.experience, accent),
          c.experience.first.sectionSpace,
        ),
      if (c.education.isNotEmpty)
        ...section(
          'EDUCATION',
          _entries(c.education, accent),
          c.education.first.sectionSpace,
        ),
      if (c.skills.isNotEmpty)
        ...section('SKILLS', [_chips(c.skills, PdfColors.grey200)]),
      if (c.projects.isNotEmpty)
        ...section(
          'PROJECTS',
          _entries(c.projects, accent),
          c.projects.first.sectionSpace,
        ),
      if (c.certifications.isNotEmpty)
        ...section(
          'CERTIFICATIONS',
          _entries(c.certifications, accent),
          c.certifications.first.sectionSpace,
        ),
      if (c.languages.isNotEmpty)
        ...section('LANGUAGES', [
          pw.Text(c.languages.join('   •   '), style: _bodyStyle),
        ]),
    ],
  );
}
