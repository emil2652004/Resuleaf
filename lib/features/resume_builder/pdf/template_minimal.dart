part of 'resume_pdf.dart';

/// Black and white, with section labels down the left side.
pw.Page _minimal(_Content c, pw.ThemeData theme) {
  // Where the text column starts; headings sit in the margin to its left.
  const gutter = 116.0;

  List<pw.Widget> section(
    String title,
    List<pw.Widget> children, [
    double space = _textSpace,
  ]) => [
    pw.NewPage(freeSpace: space),
    pw.SizedBox(height: 13),
    pw.Divider(color: PdfColors.grey400, thickness: 0.5, height: 1),
    pw.SizedBox(height: 12),
    _beside(
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 1.5),
        // A long heading continues below, not in the text column.
        child: pw.SizedBox(
          width: gutter - 10,
          child: pw.Text(
            title.toUpperCase(),
            style: const pw.TextStyle(
              fontSize: 8.5,
              color: _quiet,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    ),
    for (final child in children) _inset(child, left: gutter),
  ];

  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(48, 48, 48, 26),
    theme: theme,
    maxPages: _maxPages,
    footer: _footer(c),
    build: (context) => [
      _name(
        c.name,
        const pw.TextStyle(fontSize: 30, color: _ink, letterSpacing: -0.4),
      ),
      ..._jobTitle(c, _quiet),
      if (c.contacts.isNotEmpty) ...[
        pw.SizedBox(height: 4),
        _contactLine(c.contacts),
      ],
      pw.SizedBox(height: 5),
      ..._sections(
        c,
        section: section,
        entries: (list) => _entries(list, _quiet),
        accent: _quiet,
      ),
    ],
  );
}
