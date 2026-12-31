import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../brand.dart';
import '../../ui.dart';
import '../billing/pro_screen.dart';
import '../splash/splash_screen.dart';
import 'pdf/resume_pdf.dart';
import 'resume_model.dart';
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

class _ResumePreviewScreenState extends State<ResumePreviewScreen>
    with PlanLimits {
  late int selectedTemplate;

  @override
  void initState() {
    super.initState();
    selectedTemplate = widget.resume.templateIndex.clamp(
      0,
      resumeTemplates.length - 1,
    );
  }

  bool get _isLocked => limited == true && isProTemplate(selectedTemplate);

  /// The template on screen. A resume can have a Pro template without a Pro
  /// plan, for example after a subscription ends. It keeps that choice, but is
  /// printed in the first free template until there is a plan again.
  int get _shown => _isLocked ? 0 : selectedTemplate;

  Future<void> _choose(int index) async {
    if (!await ensureTemplate(context, index) || !mounted) return;
    setState(() => selectedTemplate = index);
    widget.onTemplateChanged?.call(index);
  }

  Future<Uint8List> generatePdf(PdfPageFormat format) async {
    final fonts = await ResumeFonts.load();
    return composeResumePdf(widget.resume, _shown, fonts).save();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.resume.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = '${appName}_${owner.isEmpty ? 'Resume' : owner}.pdf';

    return Scaffold(
      appBar: AppBar(title: const Text('Resume Preview')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 4, 0, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SectionHeading('Choose your template'),
                ),
                const SizedBox(height: 10),
                TemplatePicker(
                  selected: _shown,
                  showLocks: limited == true,
                  onSelected: _choose,
                ),
                if (_isLocked)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: InfoNote(
                      '${resumeTemplates[selectedTemplate]} needs Pro. Your '
                      'resume is shown in ${resumeTemplates[_shown]} instead.',
                      icon: Icons.lock_outline,
                      color: appAmber,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            // Waits for the plan, so that a locked template is never shown.
            child: limited == null && isProTemplate(selectedTemplate)
                ? const Center(child: CircularProgressIndicator())
                : PdfPreview(
                    key: ValueKey(_shown),
                    build: generatePdf,
                    // The preview's own buttons have no names for screen readers.
                    allowPrinting: false,
                    allowSharing: false,
                    actions: [
                      PdfPreviewAction(
                        icon: const Icon(Icons.print, semanticLabel: 'Print'),
                        onPressed: (_, build, format) =>
                            SplashScreen.withoutReplay(
                              () => Printing.layoutPdf(
                                onLayout: build,
                                name: fileName,
                                format: format,
                              ),
                            ),
                      ),
                      PdfPreviewAction(
                        icon: const Icon(
                          Icons.share,
                          semanticLabel: 'Share PDF',
                        ),
                        onPressed: (context, build, format) {
                          // Where an iPad points its share sheet.
                          final box = context.findRenderObject()! as RenderBox;
                          final bounds =
                              box.localToGlobal(Offset.zero) & box.size;
                          SplashScreen.withoutReplay(
                            () async => Printing.sharePdf(
                              bytes: await build(format),
                              bounds: bounds,
                              filename: fileName,
                            ),
                          );
                        },
                      ),
                    ],
                    actionBarTheme: const PdfActionBarTheme(
                      backgroundColor: appSurface,
                      iconColor: Colors.white,
                      elevation: 0,
                    ),
                    scrollViewDecoration: const BoxDecoration(color: appField),
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    canDebug: false,
                    initialPageFormat: PdfPageFormat.a4,
                    pdfPreviewPageDecoration: const BoxDecoration(
                      color: Colors.white,
                    ),
                    loadingWidget: const Center(
                      child: CircularProgressIndicator(),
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
