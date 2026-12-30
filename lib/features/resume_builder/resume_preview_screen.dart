import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../brand.dart';
import 'pdf/resume_pdf.dart';
import 'resume_builder_screen.dart';
import 'template_picker.dart';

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

  @override
  void initState() {
    super.initState();
    selectedTemplate = widget.resume.templateIndex.clamp(
      0,
      resumeTemplates.length - 1,
    );
  }

  Future<Uint8List> generatePdf(PdfPageFormat format) async {
    final fonts = await ResumeFonts.load();
    return composeResumePdf(widget.resume, selectedTemplate, fonts).save();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.resume.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = '${appName}_${owner.isEmpty ? 'Resume' : owner}.pdf';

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
                TemplatePicker(
                  selected: selectedTemplate,
                  onSelected: (index) {
                    setState(() => selectedTemplate = index);
                    widget.onTemplateChanged?.call(index);
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: PdfPreview(
              key: ValueKey(selectedTemplate),
              build: generatePdf,
              // The preview's own buttons have no names for screen readers.
              allowPrinting: false,
              allowSharing: false,
              actions: [
                PdfPrintAction(
                  jobName: fileName,
                  icon: const Icon(Icons.print, semanticLabel: 'Print'),
                ),
                PdfShareAction(
                  filename: fileName,
                  icon: const Icon(Icons.share, semanticLabel: 'Share PDF'),
                ),
              ],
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
