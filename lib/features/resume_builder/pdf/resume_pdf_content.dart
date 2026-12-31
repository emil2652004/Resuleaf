part of 'resume_pdf.dart';

/// Room a heading needs together with a line or two of text, so it never ends
/// a page on its own.
const double _textSpace = 58;

/// Room an entry needs to keep its title with the first lines under it.
const double _entrySpace = 70;

/// Generous, so very long resumes still build.
const int _maxPages = 60;

const _ink = PdfColor.fromInt(0xFF1F2430);
const _bodyColor = PdfColor.fromInt(0xFF3D4350);
const _quiet = PdfColor.fromInt(0xFF667085);

const _bodyStyle = pw.TextStyle(
  fontSize: 10,
  lineSpacing: 2.5,
  color: _bodyColor,
);

/// One job, degree, project, certification, award or activity.
class _Entry {
  _Entry(String title, String subtitle, [this.meta = '', this.body = ''])
    // Without a title, the next line takes its place.
    : title = title.trim().isEmpty ? subtitle.trim() : title.trim(),
      subtitle = title.trim().isEmpty ? '' : subtitle.trim();

  final String title, subtitle, meta, body;

  /// Room a section needs when this is its first entry: the heading, the
  /// entry's own lines and the start of its description.
  double get sectionSpace =>
      62.0 + (subtitle.isEmpty ? 0 : 15) + (body.trim().isEmpty ? 0 : 34);
}

/// One way to reach the person, and where tapping it leads, if anywhere.
class _Contact {
  const _Contact(this.text, [this.url]);

  /// A web address, printed without the parts nobody types.
  factory _Contact.web(String address) => _Contact(
    address
        .replaceFirst(RegExp(r'^https?://', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^www\.', caseSensitive: false), '')
        .replaceFirst(RegExp(r'/$'), ''),
    _webLink(address),
  );

  final String text;
  final String? url;
}

/// [text] as a link, or null if it does not look like a web address.
String? _webLink(String text) {
  if (!RegExp(r'^\S+\.[a-zA-Z]{2,}(/\S*)?$').hasMatch(text)) return null;
  final uri = Uri.tryParse(
    text.contains(RegExp(r'^https?://', caseSensitive: false))
        ? text
        : 'https://$text',
  );
  // Only plain ASCII can be stored as a link in a PDF.
  return uri?.toString();
}

/// A resume reduced to what actually gets printed.
class _Content {
  _Content(ResumeData r)
    : name = r.name.trim().isEmpty ? 'Your Name' : r.name.trim(),
      contacts = [
        if (r.email.trim().isNotEmpty)
          _Contact(
            r.email.trim(),
            Uri(scheme: 'mailto', path: r.email.trim()).toString(),
          ),
        if (r.phone.trim().isNotEmpty) _Contact(r.phone.trim()),
        if (r.location.trim().isNotEmpty) _Contact(r.location.trim()),
        if (r.linkedin.trim().isNotEmpty) _Contact.web(r.linkedin.trim()),
        if (r.website.trim().isNotEmpty) _Contact.web(r.website.trim()),
      ],
      jobTitle = r.jobTitle.trim(),
      summary = r.summary.trim(),
      skills = _filled(r.skills.split(RegExp(r'[,;\n]'))),
      experience = [
        for (final e in r.experience)
          if (!e.isEmpty)
            _Entry(
              e.role,
              _filled([e.company, e.location]).join(' • '),
              _filled([e.start, e.end]).join(' – '),
              e.description,
            ),
      ],
      education = [
        for (final e in r.education)
          if (!e.isEmpty)
            _Entry(
              e.degree,
              _filled([e.institution, e.grade]).join(' • '),
              e.year.trim(),
            ),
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
          if (!l.isEmpty) _filled([l.name, l.level]).join(' – '),
      ],
      awards = [
        for (final a in r.awards)
          if (!a.isEmpty)
            _Entry(a.title, a.issuer, a.year.trim(), a.description),
      ],
      volunteering = [
        for (final v in r.volunteering)
          if (!v.isEmpty)
            _Entry(v.role, v.organization, v.period.trim(), v.description),
      ],
      customTitle = r.customTitle.trim().isEmpty
          ? 'Additional Information'
          : r.customTitle.trim(),
      customText = r.customText.trim();

  final String name, jobTitle, summary, customTitle, customText;
  final List<_Contact> contacts;
  final List<String> skills, languages;
  final List<_Entry> experience, education, projects, certifications;
  final List<_Entry> awards, volunteering;

  /// The first letters of the first and last name.
  String get initials {
    final words = name.split(RegExp(r'\s+'));
    return [
      words.first,
      if (words.length > 1) words.last,
    ].map((w) => String.fromCharCode(w.runes.first)).join().toUpperCase();
  }

  static List<String> _filled(List<String> values) => [
    for (final v in values)
      if (v.trim().isNotEmpty) v.trim(),
  ];
}

/// Draws a heading and [children] under it. [space] is the room that must be
/// left on the page, or the section starts on the next one.
typedef _Section = List<pw.Widget> Function(
  String title,
  List<pw.Widget> children, [
  double space,
]);

/// Every section that has something in it, in the usual order.
List<pw.Widget> _sections(
  _Content c, {
  required _Section section,
  required List<pw.Widget> Function(List<_Entry>) entries,
  required PdfColor accent,

  /// How skills look. By default they are plain text.
  List<pw.Widget> Function(List<String>)? skills,
  bool showSkills = true,
  bool showLanguages = true,
}) {
  List<pw.Widget> entrySection(String title, List<_Entry> list) => list.isEmpty
      ? const []
      : section(title, entries(list), list.first.sectionSpace);

  return [
    if (c.summary.isNotEmpty)
      ...section('Summary', _paragraphs(c.summary, accent)),
    ...entrySection('Experience', c.experience),
    ...entrySection('Education', c.education),
    if (showSkills && c.skills.isNotEmpty)
      ...section('Skills', (skills ?? _inlineList)(c.skills)),
    ...entrySection('Projects', c.projects),
    ...entrySection('Certifications', c.certifications),
    ...entrySection('Awards', c.awards),
    ...entrySection('Volunteering', c.volunteering),
    if (showLanguages && c.languages.isNotEmpty)
      ...section('Languages', _inlineList(c.languages)),
    if (c.customText.isNotEmpty)
      ...section(c.customTitle, _paragraphs(c.customText, accent)),
  ];
}

/// Short items on shared lines.
List<pw.Widget> _inlineList(List<String> items) => [
  pw.Text(items.join(', '), style: _bodyStyle, overflow: pw.TextOverflow.span),
];

/// Moves [child] in from the sides. Page breaks stay as they are.
pw.Widget _inset(pw.Widget child, {double left = 0, double right = 0}) =>
    child is pw.NewPage
    ? child
    : pw.Padding(
        padding: pw.EdgeInsets.only(left: left, right: right),
        child: child,
      );

/// Takes no height, so [child] sits beside whatever comes next.
pw.Widget _beside(pw.Widget child) => pw.SizedBox(
  height: 0,
  child: pw.Stack(
    overflow: pw.Overflow.visible,
    children: [pw.Positioned(left: 0, top: 0, child: child)],
  ),
);

/// What people type at the start of a line to make a list.
final _bullet = RegExp(r'^\s*(?:[•●▪‣◦·]\s*|[-*–]\s+)(?=\S)');

/// Free text, one paragraph per line. Each may continue on the next page.
/// Lines that start with a bullet are set as a list.
List<pw.Widget> _paragraphs(String text, PdfColor accent) => [
  for (final (i, line) in text.split('\n').indexed)
    if (line.trim().isEmpty)
      pw.SizedBox(height: 5)
    else ...[
      if (i > 0) pw.SizedBox(height: 2),
      if (_bullet.firstMatch(line) case final match?) ...[
        // Keeps the bullet on the same page as its text.
        pw.NewPage(freeSpace: 20),
        _beside(pw.Text('•', style: _bodyStyle.copyWith(color: accent))),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 11),
          child: _paragraph(line.substring(match.end)),
        ),
      ] else
        _paragraph(line),
    ],
];

pw.Widget _paragraph(String text) =>
    pw.Text(text.trim(), style: _bodyStyle, overflow: pw.TextOverflow.span);

/// The title of an entry with its year on the right, and the line below.
pw.Widget _entryHeader(_Entry entry, PdfColor accent) {
  final link = _webLink(entry.subtitle);
  final subtitle = pw.Text(
    entry.subtitle,
    style: pw.TextStyle(fontSize: 10, color: accent),
  );
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Text(
              entry.title,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
          ),
          if (entry.meta.isNotEmpty) ...[
            pw.SizedBox(width: 12),
            pw.ConstrainedBox(
              constraints: const pw.BoxConstraints(maxWidth: 160),
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(top: 1.5),
                child: pw.Text(
                  entry.meta,
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(fontSize: 9.5, color: _quiet),
                ),
              ),
            ),
          ],
        ],
      ),
      if (entry.subtitle.isNotEmpty) ...[
        pw.SizedBox(height: 1),
        link == null
            ? subtitle
            : pw.UrlLink(destination: link, child: subtitle),
      ],
    ],
  );
}

/// Entries of one section, to be placed directly in a [pw.MultiPage]. The
/// first relies on the space its heading reserved.
List<pw.Widget> _entries(List<_Entry> entries, PdfColor accent) => [
  for (final (i, entry) in entries.indexed) ...[
    if (i > 0) ...[pw.SizedBox(height: 11), pw.NewPage(freeSpace: _entrySpace)],
    _entryHeader(entry, accent),
    if (entry.body.trim().isNotEmpty) ...[
      pw.SizedBox(height: 4),
      ..._paragraphs(entry.body.trim(), accent),
    ],
  ],
];

/// Skills in small boxes, filled with [fill] or outlined with [outline].
List<pw.Widget> _chips(
  List<String> skills, {
  PdfColor? fill,
  PdfColor? outline,
  double radius = 3,
}) {
  // A block of boxes cannot continue on the next page, so a long list is
  // printed as several blocks.
  const perBlock = 40;
  return [
    for (var start = 0; start < skills.length; start += perBlock) ...[
      if (start > 0) pw.SizedBox(height: 6),
      pw.Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final skill in skills.skip(start).take(perBlock))
            pw.Container(
              padding: const pw.EdgeInsets.fromLTRB(8, 3, 8, 3.5),
              decoration: pw.BoxDecoration(
                color: fill,
                border: outline == null
                    ? null
                    : pw.Border.all(color: outline, width: 0.7),
                borderRadius: pw.BorderRadius.circular(radius),
              ),
              child: pw.Text(
                skill,
                style: const pw.TextStyle(fontSize: 9.5, color: _bodyColor),
              ),
            ),
        ],
      ),
    ],
  ];
}

/// All contacts on one line, or more if they do not fit. Lines are broken here
/// and not by the text, which would leave a separator at the end of a line.
pw.Widget _contactLine(
  List<_Contact> contacts, {
  PdfColor color = _quiet,
  PdfColor? separator,
  bool centered = false,
}) {
  const size = 9.0, gap = '   •   ';
  return pw.LayoutBuilder(
    builder: (context, constraints) {
      final font = pw.Theme.of(context).defaultTextStyle.font!.getFont(context);
      double width(String text) => font.stringMetrics(text).advanceWidth * size;

      final lines = <List<_Contact>>[];
      var used = 0.0;
      for (final contact in contacts) {
        final needed = width(gap) + width(contact.text);
        if (lines.isEmpty || used + needed > constraints!.maxWidth) {
          lines.add([contact]);
          used = width(contact.text);
        } else {
          lines.last.add(contact);
          used += needed;
        }
      }
      return pw.Column(
        crossAxisAlignment: centered
            ? pw.CrossAxisAlignment.center
            : pw.CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            pw.RichText(
              textAlign: centered ? pw.TextAlign.center : pw.TextAlign.left,
              text: pw.TextSpan(
                style: pw.TextStyle(fontSize: size, color: color),
                children: [
                  for (final (i, contact) in line.indexed) ...[
                    if (i > 0)
                      pw.TextSpan(
                        text: gap,
                        style: pw.TextStyle(color: separator ?? color),
                      ),
                    pw.TextSpan(
                      text: contact.text,
                      annotation: contact.url == null
                          ? null
                          : pw.AnnotationUrl(contact.url!),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// One contact in a narrow column. An address that is a little too long gets
/// smaller, and a longer one continues on the next line after a sign.
pw.Widget _contactItem(_Contact contact, pw.TextStyle style) {
  const smallest = 7.5;
  final child = pw.LayoutBuilder(
    builder: (context, constraints) {
      final font = pw.Theme.of(context).defaultTextStyle.font!.getFont(context);
      final room = constraints!.maxWidth;
      double width(String text) => font.stringMetrics(text).advanceWidth;

      final fits = room / width(contact.text);
      if (contact.text.contains(' ') || fits >= style.fontSize!) {
        return pw.Text(contact.text, style: style);
      }
      if (fits >= smallest) {
        // A little less, so that rounding cannot cause a break.
        return pw.Text(
          contact.text,
          style: style.copyWith(fontSize: fits * 0.99),
        );
      }
      final lines = [''];
      for (final part in contact.text.split(RegExp(r'(?<=[@/._-])'))) {
        final longer = lines.last + part;
        if (lines.last.isEmpty || width(longer) * 8.5 <= room) {
          lines.last = longer;
        } else {
          lines.add(part);
        }
      }
      return pw.Text(lines.join('\n'), style: style.copyWith(fontSize: 8.5));
    },
  );
  return contact.url == null
      ? child
      : pw.UrlLink(destination: contact.url!, child: child);
}

/// The person's name, small enough that no part of it is cut in two.
pw.Widget _name(
  String name,
  pw.TextStyle style, {
  pw.TextAlign align = pw.TextAlign.left,
}) => pw.LayoutBuilder(
  builder: (context, constraints) {
    final theme = pw.Theme.of(context).defaultTextStyle;
    final isBold = style.fontWeight == pw.FontWeight.bold;
    final font = (isBold ? theme.fontBold : theme.fontNormal)!.getFont(context);
    // The spacing shrinks together with the letters.
    final full = style.fontSize!;
    final letters = style.letterSpacing ?? 0, lines = style.lineSpacing ?? 0;
    var scale = 1.0;
    for (final word in name.split(RegExp(r'\s+'))) {
      final width =
          font.stringMetrics(word).advanceWidth * full + letters * word.length;
      final fits = constraints!.maxWidth / width * 0.98;
      if (fits < scale) scale = fits;
    }
    if (full * scale < 10) scale = 10 / full;
    return pw.Text(
      name,
      textAlign: align,
      style: style.copyWith(
        fontSize: full * scale,
        letterSpacing: letters * scale,
        lineSpacing: lines * scale,
      ),
    );
  },
);

/// The professional title, to go under the name. Nothing if there is none.
List<pw.Widget> _jobTitle(
  _Content c,
  PdfColor color, {
  double size = 12,
  pw.TextAlign align = pw.TextAlign.left,
}) => [
  if (c.jobTitle.isNotEmpty) ...[
    pw.SizedBox(height: 2),
    pw.Text(
      c.jobTitle,
      textAlign: align,
      maxLines: 3,
      style: pw.TextStyle(fontSize: size, color: color),
    ),
  ],
];

/// The name and page number, if there is more than one page. The height is
/// always the same, because the page count is not known during layout.
pw.Widget Function(pw.Context) _footer(_Content c) =>
    (context) => pw.Container(
      height: 20,
      alignment: pw.Alignment.bottomRight,
      child: context.pagesCount < 2
          ? null
          : pw.Text(
              '${c.name}   •   ${context.pageNumber} / ${context.pagesCount}',
              maxLines: 1,
              style: const pw.TextStyle(fontSize: 8, color: _quiet),
            ),
    );
