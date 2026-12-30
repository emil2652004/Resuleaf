part of 'resume_pdf.dart';

const double _sidebarWidth = 180;
const double _sidebarPadding = 20;

/// Height the sidebar can fill on the first page without running off it.
const double _sidebarCapacity = 750;

/// A rough, deliberately high estimate of a sidebar list's height.
double _sidebarHeight(List<String> items) {
  if (items.isEmpty) return 0;
  var height = 40.0;
  for (final item in items) {
    // About 22 characters fit on one sidebar line.
    height += 5 + 13 * (item.length / 22).ceil();
  }
  return height;
}

/// Two columns: contacts, skills and languages in a blue sidebar.
///
/// The sidebar is printed on the first page only. A list too long for it moves
/// into the main column, where it can continue onto more pages.
pw.Page _modern(_Content c, pw.ThemeData theme) {
  const accent = PdfColors.blue800;
  const tint = PdfColor.fromInt(0xFFE8EEFC);

  var room = _sidebarCapacity - _sidebarHeight(c.contacts);
  bool takes(List<String> items) {
    final height = _sidebarHeight(items);
    if (items.isEmpty || height > room) return false;
    room -= height;
    return true;
  }

  final languagesAside = takes(c.languages);
  final skillsAside = takes(c.skills);

  pw.Widget sidebarList(String title, List<String> items) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.SizedBox(height: 18),
      pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: accent,
          letterSpacing: 1,
        ),
      ),
      pw.SizedBox(height: 8),
      for (final item in items)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 5),
          child: pw.Text(item, style: const pw.TextStyle(fontSize: 9)),
        ),
    ],
  );

  List<pw.Widget> section(
    String title,
    List<pw.Widget> children, [
    double space = _textSpace,
  ]) => [
    pw.NewPage(freeSpace: space),
    pw.SizedBox(height: 14),
    pw.Row(
      children: [
        pw.Container(width: 4, height: 14, color: accent),
        pw.SizedBox(width: 7),
        pw.Text(
          title,
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
      ],
    ),
    pw.SizedBox(height: 9),
    ...children,
  ];

  return pw.MultiPage(
    pageTheme: pw.PageTheme(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(_sidebarWidth + 26, 40, 34, 32),
      theme: theme,
      buildBackground: (context) => pw.FullPage(
        ignoreMargins: true,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              width: _sidebarWidth,
              color: tint,
              padding: const pw.EdgeInsets.fromLTRB(
                _sidebarPadding,
                30,
                _sidebarPadding,
                20,
              ),
              child: context.pageNumber > 1
                  ? pw.SizedBox()
                  : pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (c.contacts.isNotEmpty)
                          sidebarList('CONTACT', c.contacts),
                        if (skillsAside) sidebarList('SKILLS', c.skills),
                        if (languagesAside)
                          sidebarList('LANGUAGES', c.languages),
                      ],
                    ),
            ),
          ],
        ),
      ),
    ),
    maxPages: _maxPages,
    footer: _footer,
    build: (context) => [
      pw.Text(
        c.name,
        style: pw.TextStyle(
          fontSize: 28,
          fontWeight: pw.FontWeight.bold,
          color: accent,
        ),
      ),
      if (c.summary.isNotEmpty) ...section('Profile', _paragraphs(c.summary)),
      if (c.experience.isNotEmpty)
        ...section(
          'Experience',
          _entries(c.experience, accent),
          c.experience.first.sectionSpace,
        ),
      if (c.education.isNotEmpty)
        ...section(
          'Education',
          _entries(c.education, accent),
          c.education.first.sectionSpace,
        ),
      if (c.projects.isNotEmpty)
        ...section(
          'Projects',
          _entries(c.projects, accent),
          c.projects.first.sectionSpace,
        ),
      if (c.certifications.isNotEmpty)
        ...section(
          'Certifications',
          _entries(c.certifications, accent),
          c.certifications.first.sectionSpace,
        ),
      if (c.skills.isNotEmpty && !skillsAside)
        ...section('Skills', [_chips(c.skills, tint)]),
      if (c.languages.isNotEmpty && !languagesAside)
        ...section('Languages', [
          pw.Text(
            c.languages.join('   •   '),
            style: _bodyStyle,
            overflow: pw.TextOverflow.span,
          ),
        ]),
    ],
  );
}
