import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../billing/pro_screen.dart';
import '../../ui.dart';
import '../resume_builder/resume_model.dart';
import '../resumes/resume_actions.dart';
import '../splash/splash_screen.dart';
import 'ai_service.dart';
import 'ai_widgets.dart';

Future<void> openUpload(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => const UploadScreen()),
);

/// The limit of the backend, see backend/src/routes/parse.js.
const _maxBytes = 5 * 1024 * 1024;

/// Returns null if the user picks nothing. Throws [AiFailure].
Future<Uint8List?> pickResumeFile() async {
  try {
    final file = await SplashScreen.withoutReplay(
      () => FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx'],
      ),
    );
    if (file == null) return null;
    if ((await file.length() ?? 0) > _maxBytes) {
      throw const AiFailure('The file is too large. The limit is 5 MB.');
    }
    return await file.readAsBytes();
  } on AiFailure {
    rethrow;
  } catch (_) {
    throw const AiFailure('This file could not be opened. Try another one.');
  } finally {
    // The picker leaves a copy of the resume in the app's cache.
    FilePicker.clearTemporaryFiles().ignore();
  }
}

/// Turns a PDF or DOCX file into a resume that the user reviews and saves.
class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key, this.pick = pickResumeFile});

  final Future<Uint8List?> Function() pick;

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> with AiRequestState {
  /// Kept, so that leaving the form does not cost another AI use.
  ResumeData? _draft;
  bool _picking = false;

  Future<void> _choose() async {
    // Now, not after an AI use has been spent on a resume without room.
    if (!await ensureRoomForResume(context) || !mounted) return;
    if (!await confirmAiNotice(context) || !mounted) return;
    setState(() {
      _picking = true;
      aiError = null;
      aiLimitReached = false;
    });
    Uint8List? file;
    String? error;
    try {
      file = await widget.pick();
    } on AiFailure catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() {
      _picking = false;
      aiError = error;
    });
    if (file == null) return;

    final bytes = file;
    final draft = await runAi((ai) => ai.parseResume(bytes));
    if (draft == null) return;
    setState(() => _draft = draft);
    await _review(draft);
  }

  Future<void> _review(ResumeData draft) async {
    final saved = await openResumeBuilder(
      context,
      existing: draft,
      reviewNotice:
          'Compare every field with your file. AI can misread or miss things. '
          'Nothing is saved until you tap Save.',
    );
    if (saved && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final idle = !aiBusy && !_picking;
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Resume')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const HeroIcon(Icons.upload_file, color: appGreen),
              const SizedBox(height: 12),
              const Text(
                'Start from the resume you have',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose a PDF or Word (DOCX) file up to 5 MB. Scanned pages '
                'and password-protected files do not work.',
                textAlign: TextAlign.center,
                style: TextStyle(color: appMuted, height: 1.45),
              ),
              const SizedBox(height: 16),
              const Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [AppPill('PDF'), AppPill('DOCX')],
              ),
              const SizedBox(height: 28),
              if (aiBusy)
                const AiProgress('Reading your resume…')
              else ...[
                if (draft != null) ...[
                  AppButton(
                    label: 'Review the imported resume',
                    icon: Icons.edit_outlined,
                    onPressed: idle ? () => _review(draft) : null,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: idle ? _choose : null,
                    child: const Text('Choose another file'),
                  ),
                ] else
                  AppButton(
                    label: 'Choose a file',
                    icon: Icons.folder_open,
                    onPressed: idle ? _choose : null,
                  ),
              ],
              if (aiError != null)
                AiErrorText(aiError!, limitReached: aiLimitReached),
              const AiUsageText(),
            ],
          ),
        ),
      ),
    );
  }
}
