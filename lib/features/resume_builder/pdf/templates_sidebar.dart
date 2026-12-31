part of 'resume_pdf.dart';

const double _sidebarWidth = 182;
const double _sidebarPadding = 18;

/// Height the sidebar can fill on the first page without running off it.
const double _sidebarCapacity = 740;

/// A rough, deliberately high estimate of a sidebar list's height.
double _sidebarHeight(Iterable<String> items) {
  if (items.isEmpty) return 0;
  var height = 44.0;
  for (final item in items) {
    // About 22 characters fit on one sidebar line.
    height += 6 + 13 * (item.length / 22).ceil();
  }
  return height;
}

/// Colors and shape of a design with a sidebar.
class _SidebarLook {
  const _SidebarLook({
    required this.accent,
    required this.decoration,
    required this.heading,
    required this.text,
    this.onRight = false,
  });

  final PdfColor accent;
  final pw.BoxDecoration decoration;

  /// The colors in the sidebar.
  final PdfColor heading, text;
  final bool onRight;
}

/// Two columns: contacts, skills and languages go in a sidebar.
///
/// The sidebar is printed on the first page only. A list too long for it moves
/// into the main column, where it can continue onto more pages.
pw.Page _sidebarPage(
  _Content c,
  pw.ThemeData theme, {
  required _SidebarLook look,
  required pw.Widget name,
  required _Section section,
  required List<pw.Widget> Function(List<String>) skills,
}) {
  var room = _sidebarCapacity - _sidebarHeight(c.contacts.map((e) => e.text));
  bool takes(List<String> items) {
    final height = _sidebarHeight(items);
    if (items.isEmpty || height > room) return false;
    room -= height;
    return true;
  }

  final languagesAside = takes(c.languages);
  final skillsAside = takes(c.skills);
  final style = pw.TextStyle(fontSize: 9.5, color: look.text);

  pw.Widget sidebarList(String title, List<pw.Widget> items) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        title.toUpperCase(),
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: look.heading,
          letterSpacing: 1.2,
        ),
      ),
      pw.SizedBox(height: 7),
      for (final item in items)
        pw.Padding(padding: const pw.EdgeInsets.only(bottom: 5), child: item),
      pw.SizedBox(height: 17),
    ],
  );

  List<pw.Widget> texts(List<String> items) => [
    for (final item in items) pw.Text(item, style: style),
  ];

  const inner = _sidebarWidth + 28;
  const outer = 38.0;
  return pw.MultiPage(
    pageTheme: pw.PageTheme(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.fromLTRB(
        look.onRight ? outer : inner,
        42,
        look.onRight ? inner : outer,
        26,
      ),
      theme: theme,
      buildBackground: (context) => pw.FullPage(
        ignoreMargins: true,
        child: pw.Row(
          mainAxisAlignment: look.onRight
              ? pw.MainAxisAlignment.end
              : pw.MainAxisAlignment.start,
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              width: _sidebarWidth,
              decoration: look.decoration,
              padding: const pw.EdgeInsets.fromLTRB(
                _sidebarPadding,
                50,
                _sidebarPadding,
                20,
              ),
              child: context.pageNumber > 1
                  ? pw.SizedBox()
                  : pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (c.contacts.isNotEmpty)
                          sidebarList('Contact', [
                            for (final contact in c.contacts)
                              _contactItem(contact, style),
                          ]),
                        if (skillsAside) sidebarList('Skills', texts(c.skills)),
                        if (languagesAside)
                          sidebarList('Languages', texts(c.languages)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    ),
    maxPages: _maxPages,
    footer: _footer(c),
    build: (context) => [
      name,
      ..._jobTitle(c, look.accent, size: 13),
      ..._sections(
        c,
        section: section,
        entries: (list) => _entries(list, look.accent),
        accent: look.accent,
        skills: skills,
        showSkills: !skillsAside,
        showLanguages: !languagesAside,
      ),
    ],
  );
}

/// A light blue sidebar on the left.
pw.Page _modern(_Content c, pw.ThemeData theme) {
  const accent = PdfColor.fromInt(0xFF1D56C9);
  const tint = PdfColor.fromInt(0xFFEAF1FE);

  return _sidebarPage(
    c,
    theme,
    look: const _SidebarLook(
      accent: accent,
      decoration: pw.BoxDecoration(color: tint),
      heading: accent,
      text: _bodyColor,
    ),
    name: _name(
      c.name,
      pw.TextStyle(
        fontSize: 28,
        fontWeight: pw.FontWeight.bold,
        color: accent,
        letterSpacing: -0.2,
      ),
    ),
    section: (title, children, [space = _textSpace]) => [
      pw.NewPage(freeSpace: space),
      pw.SizedBox(height: 16),
      pw.Row(
        children: [
          pw.Container(width: 4, height: 14, color: accent),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 7),
      ...children,
    ],
    skills: (skills) => _chips(skills, fill: tint),
  );
}

/// A dark sidebar on the left.
pw.Page _slate(_Content c, pw.ThemeData theme) {
  const slate = PdfColor.fromInt(0xFF263140);
  const accent = PdfColor.fromInt(0xFF3B6C8F);

  return _sidebarPage(
    c,
    theme,
    look: const _SidebarLook(
      accent: accent,
      decoration: pw.BoxDecoration(color: slate),
      heading: PdfColor.fromInt(0xFF9CCBE8),
      text: PdfColor.fromInt(0xFFECF0F4),
    ),
    name: _name(
      c.name.toUpperCase(),
      pw.TextStyle(
        fontSize: 25,
        fontWeight: pw.FontWeight.bold,
        color: slate,
        letterSpacing: 1.6,
      ),
    ),
    section: (title, children, [space = _textSpace]) => [
      pw.NewPage(freeSpace: space),
      pw.SizedBox(height: 16),
      pw.Row(
        children: [
          pw.ConstrainedBox(
            constraints: const pw.BoxConstraints(maxWidth: 270),
            child: pw.Text(
              title.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
                color: slate,
                letterSpacing: 1.6,
              ),
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Container(
              height: 0.8,
              color: const PdfColor.fromInt(0xFFC3CCD6),
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 7),
      ...children,
    ],
    skills: (skills) =>
        _chips(skills, fill: const PdfColor.fromInt(0xFFE9EEF2)),
  );
}

/// A very large name, and a sidebar on the right behind a thin line.
pw.Page _coral(_Content c, pw.ThemeData theme) {
  const coral = PdfColor.fromInt(0xFFE4573D);
  // Dark enough to read when small.
  const accent = PdfColor.fromInt(0xFFB93A22);

  return _sidebarPage(
    c,
    theme,
    look: const _SidebarLook(
      accent: accent,
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFFFF6F3),
        border: pw.Border(left: pw.BorderSide(color: coral, width: 2)),
      ),
      heading: accent,
      text: _bodyColor,
      onRight: true,
    ),
    name: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _name(
          c.name,
          pw.TextStyle(
            fontSize: 36,
            fontWeight: pw.FontWeight.bold,
            color: _ink,
            letterSpacing: -0.8,
            lineSpacing: -8,
          ),
        ),
        pw.SizedBox(height: 7),
        pw.Container(width: 54, height: 5, color: coral),
        pw.SizedBox(height: 4),
      ],
    ),
    section: (title, children, [space = _textSpace]) => [
      pw.NewPage(freeSpace: space),
      pw.SizedBox(height: 16),
      pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 15,
          fontWeight: pw.FontWeight.bold,
          color: accent,
        ),
      ),
      pw.SizedBox(height: 5),
      ...children,
    ],
    skills: (skills) =>
        _chips(skills, outline: const PdfColor.fromInt(0xFFF0B3A6), radius: 9),
  );
}
