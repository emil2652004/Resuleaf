part of 'resume_pdf.dart';

/// Entries hang on a line down the left side, with a dot for each.
pw.Page _timeline(_Content c, pw.ThemeData theme) {
  const accent = PdfColor.fromInt(0xFF0F766E);
  const line = PdfColor.fromInt(0xFFB5DAD5);
  const indent = 20.0;
  const lineLeft = 4.5;

  List<pw.Widget> section(
    String title,
    List<pw.Widget> children, [
    double space = _textSpace,
  ]) => [
    pw.NewPage(freeSpace: space),
    pw.SizedBox(height: 13),
    pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
        color: accent,
      ),
    ),
    pw.SizedBox(height: 6),
    ...children,
  ];

  /// Continues the line beside [child].
  pw.Widget onLine(pw.Widget child) => child is pw.NewPage
      ? child
      : pw.Padding(
          padding: const pw.EdgeInsets.only(left: lineLeft),
          child: pw.DecoratedBox(
            decoration: const pw.BoxDecoration(
              border: pw.Border(left: pw.BorderSide(color: line, width: 1.2)),
            ),
            child: _inset(child, left: indent - lineLeft),
          ),
        );

  /// Not drawn as a character, so that it does not end up in copied text.
  pw.Widget withDot(pw.Widget header) => pw.Stack(
    overflow: pw.Overflow.visible,
    children: [
      onLine(header),
      pw.Positioned(
        left: 0,
        top: 3.5,
        child: pw.Container(
          width: 9,
          height: 9,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            color: PdfColors.white,
            border: pw.Border.all(color: accent, width: 2),
          ),
        ),
      ),
    ],
  );

  List<pw.Widget> entries(List<_Entry> list) => [
    for (final (i, entry) in list.indexed) ...[
      if (i > 0) ...[
        onLine(pw.SizedBox(height: 11)),
        pw.NewPage(freeSpace: _entrySpace),
      ],
      withDot(_entryHeader(entry, accent)),
      if (entry.body.trim().isNotEmpty) ...[
        onLine(pw.SizedBox(height: 4)),
        ..._paragraphs(entry.body.trim(), accent).map(onLine),
      ],
    ],
  ];

  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(48, 40, 48, 26),
    theme: theme,
    maxPages: _maxPages,
    footer: _footer(c),
    build: (context) => [
      _name(
        c.name,
        pw.TextStyle(
          fontSize: 30,
          fontWeight: pw.FontWeight.bold,
          color: _ink,
          letterSpacing: -0.3,
        ),
      ),
      ..._jobTitle(c, accent, size: 13),
      if (c.contacts.isNotEmpty) ...[
        pw.SizedBox(height: 4),
        _contactLine(c.contacts, separator: accent),
      ],
      pw.SizedBox(height: 10),
      pw.Container(width: double.infinity, height: 2.5, color: accent),
      ..._sections(
        c,
        section: section,
        entries: entries,
        accent: accent,
        skills: (skills) =>
            _chips(skills, fill: const PdfColor.fromInt(0xFFE3F3F1)),
      ),
    ],
  );
}
