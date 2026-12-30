import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'resume_builder_screen.dart';

class ResumePreviewScreen extends StatefulWidget {
  final ResumeData resume;
  final ValueChanged<int>? onTemplateChanged;

  const ResumePreviewScreen({
    super.key,
    required this.resume,
    this.onTemplateChanged,
  });

  @override
  State<ResumePreviewScreen> createState() => _ResumePreviewScreenState();
}

class _ResumePreviewScreenState extends State<ResumePreviewScreen> {
  late int selectedTemplate;

  static const Color background = Color(0xFF080B16);
  static const Color blue = Color(0xFF657BFF);
  static const Color muted = Color(0xFF929BB5);

  @override
  void initState() {
    super.initState();
    selectedTemplate = widget.resume.templateIndex.clamp(
      0,
      resumeTemplates.length - 1,
    );
  }

  Future<Uint8List> generatePdf(PdfPageFormat format) async {
    final resume = widget.resume;
    final document = pw.Document();

    final accent = selectedTemplate == 1
        ? PdfColors.blue700
        : selectedTemplate == 2
        ? PdfColors.black
        : PdfColors.indigo800;

    final isModern = selectedTemplate == 1;
    final isMinimal = selectedTemplate == 2;

    final experience = resume.experience.where((e) => !e.isEmpty).toList();

    final education = resume.education.where((e) => !e.isEmpty).toList();

    final skills = resume.skills
        .split(RegExp(r'[,;\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(48, 45, 48, 45),
        theme: pw.ThemeData.withFont(
          base: await PdfGoogleFonts.notoSansRegular(),
          bold: await PdfGoogleFonts.notoSansBold(),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'Resume  •  ${context.pageNumber}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          // HEADER
          buildHeader(
            resume: resume,
            accent: accent,
            isModern: isModern,
            isMinimal: isMinimal,
          ),

          if (resume.summary.trim().isNotEmpty)
            ...pdfSection('PROFESSIONAL SUMMARY', accent, [
              pw.Text(
                resume.summary.trim(),
                style: const pw.TextStyle(
                  fontSize: 10.5,
                  lineSpacing: 4,
                  color: PdfColors.grey800,
                ),
                textAlign: pw.TextAlign.justify,
              ),
            ], isMinimal),

          // EXPERIENCE
          if (experience.isNotEmpty)
            ...pdfSection(
              'WORK EXPERIENCE',
              accent,
              experience.map((e) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 14),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        e.role,
                        style: pw.TextStyle(
                          fontSize: 11.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        e.company,
                        style: pw.TextStyle(fontSize: 10, color: accent),
                      ),
                      if (e.description.trim().isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 6),
                          child: pw.Text(
                            e.description,
                            style: const pw.TextStyle(
                              fontSize: 10,
                              lineSpacing: 4,
                              color: PdfColors.grey800,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
              isMinimal,
            ),

          // EDUCATION
          if (education.isNotEmpty)
            ...pdfSection(
              'EDUCATION',
              accent,
              education.map((e) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 12),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        e.degree,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        e.institution,
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey800,
                        ),
                      ),
                      if (e.year.trim().isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 3),
                          child: pw.Text(
                            e.year,
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey600,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
              isMinimal,
            ),

          // SKILLS
          if (skills.isNotEmpty)
            ...pdfSection('SKILLS', accent, [
              pw.Wrap(
                spacing: 7,
                runSpacing: 7,
                children: skills.map((skill) {
                  return pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: pw.BoxDecoration(
                      color: isMinimal ? PdfColors.grey200 : PdfColors.grey100,
                      borderRadius: pw.BorderRadius.circular(3),
                    ),
                    child: pw.Text(
                      skill,
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        color: PdfColors.grey800,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ], isMinimal),

          ...extraSection(
            'PROJECTS',
            [
              for (final p in resume.projects) [p.title, p.link, p.description],
            ],
            accent,
            isMinimal,
          ),
          ...extraSection(
            'CERTIFICATIONS',
            [
              for (final c in resume.certifications) [c.name, c.issuer, c.year],
            ],
            accent,
            isMinimal,
          ),
          ...extraSection(
            'LANGUAGES',
            [
              for (final l in resume.languages) [l.name, l.level],
            ],
            accent,
            isMinimal,
            oneLine: true,
          ),
        ],
      ),
    );

    return document.save();
  }

  pw.Widget buildHeader({
    required ResumeData resume,
    required PdfColor accent,
    required bool isModern,
    required bool isMinimal,
  }) {
    final name = resume.name.trim().isEmpty ? 'Your Name' : resume.name.trim();

    final contacts = [
      resume.email,
      resume.phone,
      resume.location,
      resume.linkedin,
    ].where((s) => s.trim().isNotEmpty).toList();

    final contactColor = isModern ? PdfColors.white : PdfColors.grey700;

    final nameColor = isModern ? PdfColors.white : accent;

    return pw.Container(
      width: double.infinity,
      padding: pw.EdgeInsets.only(
        left: isModern ? 18 : 0,
        right: isModern ? 18 : 0,
        top: isModern ? 18 : 4,
        bottom: isModern ? 18 : 16,
      ),
      decoration: pw.BoxDecoration(
        color: isModern ? accent : PdfColors.white,
        border: isModern
            ? null
            : pw.Border(
                bottom: pw.BorderSide(
                  color: accent,
                  width: isMinimal ? 0.8 : 2,
                ),
              ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            name,
            style: pw.TextStyle(
              fontSize: 27,
              fontWeight: pw.FontWeight.bold,
              color: nameColor,
              letterSpacing: isMinimal ? 0 : 0.3,
            ),
          ),
          if (contacts.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 10),
              child: pw.Wrap(
                spacing: 14,
                runSpacing: 7,
                children: contacts.map((contact) {
                  return pw.Text(
                    contact.trim(),
                    style: pw.TextStyle(fontSize: 9, color: contactColor),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  List<pw.Widget> pdfSection(
    String title,
    PdfColor accent,
    List<pw.Widget> children,
    bool isMinimal,
  ) {
    return [
      pw.SizedBox(height: 23),
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.only(bottom: 7),
        decoration: pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(
              color: isMinimal ? PdfColors.grey400 : PdfColors.grey300,
              width: 0.7,
            ),
          ),
        ),
        child: pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: accent,
            letterSpacing: 1,
          ),
        ),
      ),
      pw.SizedBox(height: 12),
      ...children,
    ];
  }

  List<pw.Widget> extraSection(
    String title,
    List<List<String>> entries,
    PdfColor accent,
    bool isMinimal, {
    bool oneLine = false,
  }) {
    if (entries.isEmpty) return [];

    return pdfSection(title, accent, [
      for (final e in entries)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 9),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (oneLine)
                pw.Text(
                  e.where((v) => v.isNotEmpty).join(' - '),
                  style: const pw.TextStyle(fontSize: 10),
                )
              else
                for (final (i, line) in e.where((v) => v.isNotEmpty).indexed)
                  pw.Text(
                    line,
                    style: pw.TextStyle(
                      fontSize: i == 0 ? 11 : 10,
                      fontWeight: i == 0 ? pw.FontWeight.bold : null,
                    ),
                  ),
            ],
          ),
        ),
    ], isMinimal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        title: const Text('Resume Preview'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose your template',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: resumeTemplates.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final selected = selectedTemplate == index;

                      return ChoiceChip(
                        label: Text(resumeTemplates[index]),
                        selected: selected,
                        selectedColor: blue,
                        backgroundColor: const Color(0xFF11182B),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : muted,
                        ),
                        onSelected: (_) {
                          setState(() {
                            selectedTemplate = index;
                          });
                          widget.onTemplateChanged?.call(index);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: PdfPreview(
              key: ValueKey(selectedTemplate),
              build: generatePdf,
              pdfFileName:
                  'ResumeAI_${widget.resume.name.isEmpty ? "Resume" : widget.resume.name.replaceAll(RegExp(r"[^a-zA-Z0-9_-]"), "_")}.pdf',
              allowPrinting: true,
              allowSharing: true,
              canChangePageFormat: false,
              canChangeOrientation: false,
              initialPageFormat: PdfPageFormat.a4,
              pdfPreviewPageDecoration: const BoxDecoration(
                color: Colors.white,
              ),
              loadingWidget: const Center(
                child: CircularProgressIndicator(color: blue),
              ),
              onError: (context, error) => Center(
                child: Text(
                  'Unable to generate PDF: $error',
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
