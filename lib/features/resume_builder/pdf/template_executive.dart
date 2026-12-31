part of 'resume_pdf.dart';

/// A navy band across the page, with gold details.
pw.Page _executive(_Content c, pw.ThemeData theme) {
  const navy = PdfColor.fromInt(0xFF14233F);
  const gold = PdfColor.fromInt(0xFFC29A4B);
  const darkGold = PdfColor.fromInt(0xFF8A6A25);
  const side = 50.0;

  List<pw.Widget> section(
    String title,
    List<pw.Widget> children, [
    double space = _textSpace,
  ]) => [
    pw.NewPage(freeSpace: space),
    pw.SizedBox(height: 14),
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 11.5,
            fontWeight: pw.FontWeight.bold,
            color: navy,
            letterSpacing: 1.4,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Container(width: 30, height: 2, color: gold),
      ],
    ),
    pw.SizedBox(height: 7),
    ...children,
  ];

  final footer = _footer(c);
  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    // The band reaches the edges, so everything else brings its own margin.
    margin: const pw.EdgeInsets.only(bottom: 26),
    theme: theme,
    maxPages: _maxPages,
    header: (context) => pw.SizedBox(height: context.pageNumber > 1 ? 44 : 0),
    footer: (context) => _inset(footer(context), right: side),
    build: (context) => [
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.fromLTRB(side, 32, side, 24),
        decoration: const pw.BoxDecoration(
          color: navy,
          border: pw.Border(bottom: pw.BorderSide(color: gold, width: 3)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _name(
              c.name,
              pw.TextStyle(
                fontSize: 29,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                letterSpacing: 0.3,
              ),
            ),
            ..._jobTitle(c, gold, size: 13),
            if (c.contacts.isNotEmpty) ...[
              pw.SizedBox(height: 6),
              _contactLine(
                c.contacts,
                color: const PdfColor.fromInt(0xFFDCE2EE),
                separator: gold,
              ),
            ],
          ],
        ),
      ),
      pw.SizedBox(height: 7),
      for (final child in _sections(
        c,
        section: section,
        entries: (list) => _entries(list, darkGold),
        accent: darkGold,
      ))
        _inset(child, left: side, right: side),
    ],
  );
}
