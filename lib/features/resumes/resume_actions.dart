import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../billing/pro_screen.dart';
import '../resume_builder/resume_builder_screen.dart';
import '../resume_builder/resume_preview_screen.dart';
import 'resume_list_notifier.dart';

/// Runs a storage change and tells the user if it failed.
Future<void> runStorageAction(
  ScaffoldMessengerState messenger,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Could not update the resume on this device.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Opens the form for a new resume, or for [existing] to edit it, then saves
/// the result and shows its preview. Returns false if the user did not save.
///
/// [reviewNotice] is for an [existing] that is only a draft, and [hint] tells
/// what the form was opened for. A new resume uses [templateIndex].
Future<bool> openResumeBuilder(
  BuildContext context, {
  ResumeData? existing,
  String? reviewNotice,
  String? hint,
  int templateIndex = 0,
}) async {
  final notifier = context.read<ResumeListNotifier>();
  final messenger = ScaffoldMessenger.of(context);

  // A tailored or imported draft is a new resume too.
  final isNew = notifier.resumes.every((r) => r.id != existing?.id);
  if (isNew && !await ensureRoomForResume(context)) return false;
  if (!context.mounted) return false;

  final result = await Navigator.push<ResumeData>(
    context,
    MaterialPageRoute(
      builder: (_) => ResumeBuilderScreen(
        resume: existing,
        reviewNotice: reviewNotice,
        hint: hint,
        templateIndex: templateIndex,
      ),
    ),
  );
  if (result == null) return false;

  await runStorageAction(messenger, () => notifier.save(result));
  if (context.mounted) await openResumePreview(context, result);
  return true;
}

Future<void> openResumePreview(BuildContext context, ResumeData resume) async {
  final notifier = context.read<ResumeListNotifier>();
  final messenger = ScaffoldMessenger.of(context);

  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ResumePreviewScreen(
        resume: resume,
        onTemplateChanged: (index) => runStorageAction(
          messenger,
          () => notifier.setTemplate(resume.id, index),
        ),
      ),
    ),
  );
}
