part of 'resume_pdf.dart';

/// Where the text column starts; headings sit in the margin to its left.
const double _gutter = 112;

/// Black and white, with section labels down the left side.
pw.Page _minimal(_Content c, pw.ThemeData theme) {
  const ink = PdfColors.grey900;

  pw.Widget indented(pw.Widget child) => child is pw.NewPage
      ? child
      : pw.Padding(
          padding: const pw.EdgeInsets.only(left: _gutter),
          child: child,
        );

  List<pw.Widget> section(
    String label,
    List<pw.Widget> children, [
    double space = _textSpace,
  ]) => [
    pw.NewPage(freeSpace: space),
    pw.SizedBox(height: 9),
    pw.Divider(color: PdfColors.grey400, thickness: 0.5, height: 1),
    pw.SizedBox(height: 11),
    // Takes no height, so the label sits beside the first line of content.
    pw.SizedBox(
      height: 0,
      child: pw.Stack(
        overflow: pw.Overflow.visible,
        children: [
          pw.Positioned(
            left: 0,
            top: 0,
            child: pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.grey600,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    ),
    ...children.map(indented),
  ];

  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(44, 48, 44, 36),
    theme: theme,
    maxPages: _maxPages,
    footer: _footer,
    build: (context) => [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Expanded(
            child: pw.Text(
              c.name,
              style: const pw.TextStyle(fontSize: 30, color: ink),
            ),
          ),
          pw.SizedBox(width: 16),
          pw.ConstrainedBox(
            constraints: const pw.BoxConstraints(maxWidth: 200),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                for (final contact in c.contacts)
                  pw.Text(
                    contact,
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 6),
      if (c.summary.isNotEmpty) ...section('PROFILE', _paragraphs(c.summary)),
      if (c.experience.isNotEmpty)
        ...section(
          'EXPERIENCE',
          _entries(c.experience, ink),
          c.experience.first.sectionSpace,
        ),
      if (c.education.isNotEmpty)
        ...section(
          'EDUCATION',
          _entries(c.education, ink),
          c.education.first.sectionSpace,
        ),
      if (c.skills.isNotEmpty)
        ...section('SKILLS', [
          pw.Text(
            c.skills.join('  ·  '),
            style: _bodyStyle,
            overflow: pw.TextOverflow.span,
          ),
        ]),
      if (c.projects.isNotEmpty)
        ...section(
          'PROJECTS',
          _entries(c.projects, ink),
          c.projects.first.sectionSpace,
        ),
      if (c.certifications.isNotEmpty)
        ...section(
          'CERTIFICATES',
          _entries(c.certifications, ink),
          c.certifications.first.sectionSpace,
        ),
      if (c.languages.isNotEmpty)
        ...section('LANGUAGES', [
          pw.Text(c.languages.join('  ·  '), style: _bodyStyle),
        ]),
    ],
  );
}
