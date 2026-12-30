part of 'resume_pdf.dart';

/// Room a heading needs together with a line or two of text, so it never ends
/// a page on its own.
const double _textSpace = 70;

/// Room an entry needs to keep its title with the first lines under it.
const double _entrySpace = 70;

/// Generous, so very long resumes still build.
const int _maxPages = 60;

/// One job, degree, project or certification.
class _Entry {
  _Entry(String title, String subtitle, [this.meta = '', this.body = ''])
    // Without a title, the next line takes its place.
    : title = title.trim().isEmpty ? subtitle.trim() : title.trim(),
      subtitle = title.trim().isEmpty ? '' : subtitle.trim();

  final String title, subtitle, meta, body;

  /// Room a section needs when this is its first entry: the heading, the
  /// entry's own lines and the start of its description.
  double get sectionSpace =>
      58.0 +
      (subtitle.isEmpty ? 0 : 14) +
      (meta.isEmpty ? 0 : 13) +
      (body.trim().isEmpty ? 0 : 34);
}

/// A resume reduced to what actually gets printed.
class _Content {
  _Content(ResumeData r)
    : name = r.name.trim().isEmpty ? 'Your Name' : r.name.trim(),
      contacts = _filled([r.email, r.phone, r.location, r.linkedin]),
      summary = r.summary.trim(),
      skills = _filled(r.skills.split(RegExp(r'[,;\n]'))),
      experience = [
        for (final e in r.experience)
          if (!e.isEmpty) _Entry(e.role, e.company, '', e.description),
      ],
      education = [
        for (final e in r.education)
          if (!e.isEmpty) _Entry(e.degree, e.institution, e.year.trim()),
      ],
      projects = [
        for (final p in r.projects)
          if (!p.isEmpty) _Entry(p.title, p.link, '', p.description),
      ],
      certifications = [
        for (final c in r.certifications)
          if (!c.isEmpty) _Entry(c.name, c.issuer, c.year.trim()),
      ],
      languages = [
        for (final l in r.languages)
          if (!l.isEmpty) _filled([l.name, l.level]).join(' - '),
      ];

  final String name, summary;
  final List<String> contacts, skills, languages;
  final List<_Entry> experience, education, projects, certifications;

  static List<String> _filled(List<String> values) => [
    for (final v in values)
      if (v.trim().isNotEmpty) v.trim(),
  ];
}

const _bodyStyle = pw.TextStyle(
  fontSize: 10,
  lineSpacing: 3,
  color: PdfColors.grey800,
);

/// Free text, one widget per paragraph. Each may continue on the next page.
List<pw.Widget> _paragraphs(String text) => [
  for (final paragraph in text.split('\n'))
    if (paragraph.trim().isEmpty)
      pw.SizedBox(height: 6)
    else
      pw.Text(
        paragraph.trimRight(),
        style: _bodyStyle,
        overflow: pw.TextOverflow.span,
      ),
];

/// The widgets for one entry, to be placed directly in a [pw.MultiPage].
List<pw.Widget> _entry(_Entry entry, PdfColor accent) => [
  pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        entry.title,
        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
      ),
      if (entry.subtitle.isNotEmpty)
        pw.Text(
          entry.subtitle,
          style: pw.TextStyle(fontSize: 10, color: accent),
        ),
      if (entry.meta.isNotEmpty)
        pw.Text(
          entry.meta,
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
        ),
    ],
  ),
  if (entry.body.trim().isNotEmpty) ...[
    pw.SizedBox(height: 4),
    ..._paragraphs(entry.body.trim()),
  ],
];

/// Entries of one section. The first relies on the space its heading reserved.
List<pw.Widget> _entries(List<_Entry> entries, PdfColor accent) => [
  for (final (i, entry) in entries.indexed) ...[
    if (i > 0) ...[pw.SizedBox(height: 10), pw.NewPage(freeSpace: _entrySpace)],
    ..._entry(entry, accent),
  ],
];

pw.Widget _chips(List<String> skills, PdfColor color) => pw.Wrap(
  spacing: 6,
  runSpacing: 6,
  children: [
    for (final skill in skills)
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: pw.BoxDecoration(
          color: color,
          borderRadius: pw.BorderRadius.circular(3),
        ),
        child: pw.Text(
          skill,
          style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey800),
        ),
      ),
  ],
);

pw.Widget _footer(pw.Context context) => pw.Container(
  alignment: pw.Alignment.centerRight,
  padding: const pw.EdgeInsets.only(top: 10),
  child: pw.Text(
    'Resume  •  ${context.pageNumber}',
    style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
  ),
);
