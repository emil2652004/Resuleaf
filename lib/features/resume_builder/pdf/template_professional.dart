part of 'resume_pdf.dart';

/// Classic single column: centred header and ruled section headings.
pw.Page _professional(_Content c, pw.ThemeData theme) {
  const accent = PdfColor.fromInt(0xFF27346B);

  List<pw.Widget> section(
    String title,
    List<pw.Widget> children, [
    double space = _textSpace,
  ]) => [
    pw.NewPage(freeSpace: space),
    pw.SizedBox(height: 15),
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(bottom: 3),
      margin: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: accent, width: 0.8)),
      ),
      child: pw.Text(
        title.toUpperCase(),
        style: pw.TextStyle(
          fontSize: 10.5,
          fontWeight: pw.FontWeight.bold,
          color: accent,
          letterSpacing: 1.2,
        ),
      ),
    ),
    ...children,
  ];

  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(50, 44, 50, 26),
    theme: theme,
    maxPages: _maxPages,
    footer: _footer(c),
    build: (context) => [
      pw.Container(
        width: double.infinity,
        child: pw.Column(
          children: [
            _name(
              c.name,
              pw.TextStyle(
                fontSize: 26,
                fontWeight: pw.FontWeight.bold,
                color: accent,
                letterSpacing: 0.4,
              ),
              align: pw.TextAlign.center,
            ),
            ..._jobTitle(c, _bodyColor, align: pw.TextAlign.center),
            if (c.contacts.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              _contactLine(c.contacts, centered: true),
            ],
          ],
        ),
      ),
      ..._sections(
        c,
        section: section,
        entries: (list) => _entries(list, accent),
        accent: accent,
      ),
    ],
  );
}
