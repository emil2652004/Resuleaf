part of 'resume_pdf.dart';

/// Initials in a green tile, and headings on a tinted bar.
pw.Page _emerald(_Content c, pw.ThemeData theme) {
  const accent = PdfColor.fromInt(0xFF047857);
  const tint = PdfColor.fromInt(0xFFE7F5EF);

  List<pw.Widget> section(
    String title,
    List<pw.Widget> children, [
    double space = _textSpace,
  ]) => [
    pw.NewPage(freeSpace: space),
    pw.SizedBox(height: 12),
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.fromLTRB(10, 3, 10, 3.5),
      decoration: pw.BoxDecoration(
        color: tint,
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 11.5,
          fontWeight: pw.FontWeight.bold,
          color: accent,
        ),
      ),
    ),
    pw.SizedBox(height: 7),
    for (final child in children) _inset(child, left: 10, right: 10),
  ];

  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(42, 38, 42, 26),
    theme: theme,
    maxPages: _maxPages,
    footer: _footer(c),
    build: (context) => [
      pw.Row(
        children: [
          pw.Container(
            width: 58,
            height: 58,
            padding: const pw.EdgeInsets.all(8),
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(13),
            ),
            child: pw.FittedBox(
              fit: pw.BoxFit.scaleDown,
              child: pw.Text(
                c.initials,
                style: pw.TextStyle(
                  fontSize: 23,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
          ),
          pw.SizedBox(width: 16),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _name(
                  c.name,
                  pw.TextStyle(
                    fontSize: 25,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                ..._jobTitle(c, accent),
                if (c.contacts.isNotEmpty) ...[
                  pw.SizedBox(height: 2),
                  _contactLine(c.contacts, separator: accent),
                ],
              ],
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 5),
      ..._sections(
        c,
        section: section,
        entries: (list) => _entries(list, accent),
        accent: accent,
        skills: (skills) => _chips(
          skills,
          outline: const PdfColor.fromInt(0xFF8CCBB3),
          radius: 9,
        ),
      ),
    ],
  );
}
